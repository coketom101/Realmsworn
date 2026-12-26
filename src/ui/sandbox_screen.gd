extends RefCounted
# Sandbox: a battle lab (any decks, starting hands, boards, mana, Nexus, powers, seed, AI or hotseat) and a
# separate sandbox profile with everything unlocked. Nothing here touches normal progression.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Vocab = preload("res://src/content/vocabulary.gd")

var ui
var tab = "lab"
var config = {}
var seed_value = 1
var hotseat = false

func _init(main_ui):
	ui = main_ui
	reset_config()

func db():
	return ui.db

func reset_config():
	config = {"name": "Sandbox battle", "sandbox": true,
		"player": {"deck": "base:starter_veyra", "nexus": 20, "powers": [], "hand": [], "board": []},
		"enemy": {"deck": "base:deck_kael", "nexus": 20, "powers": [], "hand": [], "board": [], "personality": "midrange"}}
	for side in ["player", "enemy"]:
		if not db().decks.has(config[side]["deck"]):
			config[side]["deck"] = db().decks.keys()[0]

func load_encounter(id):
	var enc = db().encounters[id].duplicate(true)
	for side in ["player", "enemy"]:
		for key in ["powers", "hand", "board"]:
			if not enc[side].has(key):
				enc[side][key] = []
	enc["sandbox"] = true
	enc["name"] = "Sandbox: " + enc["name"]
	config = enc

# The battle config actually started: empty optional fields are dropped.
func battle_config():
	var c = config.duplicate(true)
	c["hotseat"] = hotseat
	for side in ["player", "enemy"]:
		for key in ["hand", "board", "powers"]:
			if c[side].get(key, []).is_empty():
				c[side].erase(key)
		if int(c[side].get("gems", 0)) == 0:
			c[side].erase("gems")
	if str(c.get("first", 0)) == "0":
		c.erase("first")
	return c

# Who attacks first in round 1: you, the opponent, or the seed decides.
const FIRST = [[0, "You"], [1, "Opponent"], ["random", "Random (seed)"]]

func first_index():
	var f = config.get("first", 0)
	for i in range(FIRST.size()):
		if str(FIRST[i][0]) == str(f):
			return i
	return 0

func set_first(value):
	config["first"] = value

# Unshuffled decks: both sides draw in list order.
func unshuffled():
	return config["player"].get("no_shuffle", false)

func set_unshuffled(on):
	for side in ["player", "enemy"]:
		if on:
			config[side]["no_shuffle"] = true
		else:
			config[side].erase("no_shuffle")

func start():
	ui.show_tools = true
	ui.start_config(battle_config(), seed_value)

# ---------- screen ----------
func show():
	ui.screen = "sandbox"
	var page = ui.menus._header("Sandbox")
	var tabs = HBoxContainer.new()
	page.add_child(tabs)
	for t in [["lab", "Battle lab"], ["profile", "Sandbox profile"]]:
		UITheme.tab(ui._add_button(tabs, t[1], func(): tab = t[0]; show()), tab == t[0]).custom_minimum_size = Vector2(0, 36)
	if tab == "profile":
		_profile_tab(page)
	else:
		_lab_tab(page)
	ui.render_count += 1

func _profile_tab(page):
	var panel = PanelContainer.new()
	page.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var on = ui.PROFILE == "sandbox"
	UITheme.heading(ui._add_label(v, "SANDBOX PROFILE IS ON" if on else "YOUR NORMAL PROFILE IS ON", 20), 20, UITheme.GOLD if on else UITheme.TEXT, 3, 700)
	ui._add_label(v, "The sandbox (testing) profile is a separate save. Every champion, relic, Mark and treasure is unlocked, all constellation stars are active, currencies are unlimited and any relic combination can be equipped. On Adventure, its Test tab sets each champion's level, prestige tier, stars (one by one), relic and treasure levels and test items. Adventures played here never change your normal progress.", 14)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	if on:
		UITheme.primary(ui._add_button(row, "Back to my profile", func(): ui.use_profile("default"); show()))
	else:
		UITheme.primary(ui._add_button(row, "Use the sandbox profile", func(): ui.use_profile("sandbox"); show()))
	ui._add_button(row, "Champions", func(): ui.menus.show_champions())
	ui._add_button(row, "Adventures", func(): ui.menus.show_adventures())

# Realmsworn 2.0 (astralab's sandbox): a GAME panel on top (start from, mode, who attacks first, unshuffled decks,
# seed, PLAY), one panel per side (deck, numbers, and BOARD / HAND zones that show their cards), and a card picker
# on the right. Click a zone to aim the picker at it, click a card in the picker to add it there, click a card in
# a zone to take it out.
const PICK_MAX = 48                 # cards shown in the picker at once (search or filter to find the rest)
const PICK_CARD = Vector2(90, 126)
const ZONE_CARD = Vector2(62, 86)
const PICKER_W = 356
const LIMITS = {"hand": 10, "board": 6}
const ZONE_WORDS = {"board": "Board", "hand": "Hand"}
var target = ["player", "board"]   # where a picked card goes: side, zone
var find_text = ""
var find_costs = []

# The cards the picker offers for the current target: board zones take units and landmarks only.
func pick_ids() -> Array:
	var zone = target[1]
	var needle = find_text.strip_edges().to_lower()
	var out = []
	for id in db().content_card_ids():
		var c = db().cards[id]
		if zone == "board" and not str(c.get("type", "")) in ["unit", "landmark"]:
			continue
		if not find_costs.is_empty() and not find_costs.has(min(7, int(c.get("cost", 0)))):
			continue
		if needle != "" and not str(c.get("name", "")).to_lower().contains(needle) and not str(c.get("text", "")).to_lower().contains(needle):
			continue
		out.append([int(c.get("cost", 0)), str(c.get("name", "")), id])
	# by cost, then name: sorting [cost, name, id] keys compares in the engine (a script comparator looked up both
	# cards on each of the ~50,000 comparisons: 0.15 s every time the Sandbox opened)
	out.sort()
	return out.map(func(k): return k[2])

func set_target(side, zone):
	target = [side, zone]
	show()

# Adds a card to the zone the picker aims at; false when the zone is full or cannot hold it.
func add_picked(id) -> bool:
	var list = config[target[0]].get(target[1], [])
	config[target[0]][target[1]] = list
	if list.size() >= int(LIMITS.get(target[1], 10)) or not db().cards.has(id):
		return false
	if target[1] == "board" and not str(db().cards[id].get("type", "")) in ["unit", "landmark"]:
		return false
	list.append(id)
	show()
	return true

func take_out(side, zone, i):
	var list = config[side].get(zone, [])
	if i >= 0 and i < list.size():
		list.remove_at(i)
	show()

func _lab_tab(page):
	var body = HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	_game_panel(left)
	var scroll = ScrollContainer.new()
	scroll.name = "SidesScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(scroll)
	var cols = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cols)
	_side(cols, "player", "PLAYER 1", "you, bottom")
	_side(cols, "enemy", "PLAYER 2", "opponent, top")
	_picker(body)

func _caption(parent, text):
	var l = ui._add_label(parent, text.to_upper(), 11, UITheme.GOLD_DIM)
	var f = UITheme.ui_font(600, 2)
	if f != null:
		l.add_theme_font_override("font", f)
	return l

# A caption over a control, as astralab labels its fields.
func _field(parent, text, control, width = 0):
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	parent.add_child(v)
	_caption(v, text)
	if width > 0:
		control.custom_minimum_size.x = width
	v.add_child(control)
	return v

func _game_panel(left):
	var panel = PanelContainer.new()
	panel.name = "GamePanel"
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	left.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	v.add_child(UITheme.SectionTitle.new("Game", ""))
	var row = HFlowContainer.new()   # (wraps on a 1280 page, where one row was 80-100 px too wide: UI pass 15)
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	v.add_child(row)
	var modes = HBoxContainer.new()
	modes.add_theme_constant_override("separation", 4)
	for m in [[false, "Vs bot"], [true, "Hotseat"]]:
		var b = ui._add_button(modes, m[1], func(): hotseat = m[0]; show())
		UITheme.chip(b, hotseat == m[0])
		b.name = "Mode_" + ("hotseat" if m[0] else "bot")
		b.tooltip_text = "You play both sides" if m[0] else "The bot plays the opponent"
	_field(row, "Mode", modes)
	var preset = OptionButton.new()
	preset.name = "StartFrom"
	preset.fit_to_longest_item = false
	preset.add_theme_font_override("font", ThemeDB.fallback_font)
	preset.add_item("(choose a battle)")
	preset.set_item_metadata(0, "")
	var ids = db().encounters.keys()
	ids.sort()
	for id in ids:
		preset.add_item(db().encounters[id]["name"])
		preset.set_item_metadata(preset.item_count - 1, id)
	preset.item_selected.connect(func(i):
		if preset.get_item_metadata(i) != "":
			load_encounter(preset.get_item_metadata(i))
			show())
	_field(row, "Start from", preset, 190)
	var first = OptionButton.new()
	first.name = "AttacksFirst"
	first.add_theme_font_override("font", ThemeDB.fallback_font)
	for f in FIRST:
		first.add_item(f[1])
	first.selected = first_index()
	first.item_selected.connect(func(i): set_first(FIRST[i][0]))
	_field(row, "Attacks first", first, 140)
	var seed_row = HBoxContainer.new()
	seed_row.add_theme_constant_override("separation", 4)
	var seed_box = SpinBox.new()
	seed_box.name = "Seed"
	seed_box.max_value = 2147483647
	seed_box.value = seed_value
	seed_box.custom_minimum_size.x = 110
	seed_box.value_changed.connect(func(x): seed_value = int(x))
	seed_row.add_child(seed_box)
	var dice = ui._add_button(seed_row, "Random", func(): seed_value = randi() & 0x7fffffff; show())
	dice.tooltip_text = "A new random seed"
	_field(row, "Seed", seed_row)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var play = UITheme.primary(ui._add_button(row, "Play", start))
	play.name = "StartBattle"
	play.custom_minimum_size = Vector2(140, 48)
	play.size_flags_vertical = Control.SIZE_SHRINK_END
	var row2 = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 18)
	v.add_child(row2)
	var order = CheckButton.new()
	order.name = "Unshuffled"
	order.text = "Unshuffled decks"
	order.tooltip_text = "Each deck is drawn in the order it is listed, top card first, so a battle can be set up exactly"
	order.button_pressed = unshuffled()
	order.toggled.connect(set_unshuffled)
	order.add_theme_font_override("font", ThemeDB.fallback_font)
	order.add_theme_font_size_override("font_size", 13)
	row2.add_child(order)
	var clear = ui._add_button(row2, "Clear setup", func(): reset_config(); show())
	clear.name = "ClearSetup"
	clear.add_theme_font_size_override("font_size", 12)
	ui._add_label(row2, "Click Board or Hand, then click cards on the right to add them. Click a placed card to take it out.", 12, UITheme.DIM).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _side(cols, side, title, sub):
	var s = config[side]
	var panel = PanelContainer.new()
	panel.name = "Side_" + side
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	cols.add_child(panel)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UITheme.SectionTitle.new(title, sub))
	var deck_ids = db().decks.keys()
	deck_ids.sort()
	var deck = _option(deck_ids, s.get("deck", ""), func(x): s["deck"] = x; s.erase("cards"), func(id): return db().decks[id]["name"])
	deck.name = "Deck_" + side
	deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_field(v, "Deck", deck)
	var nums = HBoxContainer.new()
	nums.add_theme_constant_override("separation", 10)
	v.add_child(nums)
	for f in [["nexus", "Nexus", 1, 200, 20], ["gems", "Mana gems", 0, 10, 0], ["spell_mana", "Spell mana", 0, 3, 0]]:
		var spin = SpinBox.new()
		spin.name = "%s_%s" % [side, f[0]]
		spin.min_value = f[2]
		spin.max_value = f[3]
		spin.value = int(s.get(f[0], f[4]))
		spin.value_changed.connect(func(x): s[f[0]] = int(x))
		_field(nums, f[1], spin, 96).tooltip_text = "0 = the normal amount" if f[0] == "gems" else ""
	if side == "enemy":
		var ai = HBoxContainer.new()
		ai.add_theme_constant_override("separation", 10)
		v.add_child(ai)
		for pick in [["personality", "AI style", Vocab.PERSONALITIES, "midrange"], ["ai_level", "AI level", Vocab.AI_LEVELS, "normal"]]:
			var o = OptionButton.new()
			o.add_theme_font_override("font", ThemeDB.fallback_font)
			for i in range(pick[2].size()):
				o.add_item(str(pick[2][i]).capitalize())
			o.select(max(0, pick[2].find(s.get(pick[0], pick[3]))))
			o.item_selected.connect(func(i): s[pick[0]] = pick[2][i])
			_field(ai, pick[1], o, 150)
	var card_ids = db().content_card_ids()
	for zone in ["board", "hand"]:
		var list = s.get(zone, [])
		s[zone] = list
		for i in range(list.size() - 1, -1, -1):   # cards from a pack that is gone now
			if not db().cards.has(list[i]) or not card_ids.has(list[i]):
				list.remove_at(i)
		_zone(v, side, zone)
	var power_ids = db().powers.keys() + db().relics.keys()
	power_ids.sort()
	_list(v, "Powers and relics", s, "powers", power_ids, func(id): return db().ability_source(id)["name"], 20)

# A BOARD or HAND zone: its cards as small cards; it lights gold while the picker adds to it.
func _zone(v, side, zone):
	var list = config[side][zone]
	var on = target == [side, zone]
	var box = PanelContainer.new()
	box.name = "Zone_%s_%s" % [side, zone]
	var st = UITheme.box(UITheme.CHOSEN_FILL if on else UITheme.BOX_FILL, Color("#f0d58a") if on else UITheme.BOX_RIM, 1, 6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 8
	if on:
		st.shadow_color = Color(UITheme.GOLD, 0.18)
		st.shadow_size = 6
	box.add_theme_stylebox_override("panel", st)
	v.add_child(box)
	var inner = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	box.add_child(inner)
	var head = Button.new()
	head.name = "Aim_%s_%s" % [side, zone]
	head.flat = true
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.text = "%s  %d / %d%s" % [ZONE_WORDS[zone].to_upper(), list.size(), LIMITS[zone], "   - adding here" if on else "   - click to add here"]
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if on else UITheme.DIM)
	var f = UITheme.ui_font(600, 2)
	if f != null:
		head.add_theme_font_override("font", f)
	head.pressed.connect(set_target.bind(side, zone))
	inner.add_child(head)
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	flow.custom_minimum_size.y = ZONE_CARD.y
	inner.add_child(flow)
	if zone == "hand":
		head.tooltip_text = "The hand is drawn at the start of the battle."
	for i in range(list.size()):
		var w = ui.CardWidget.new()
		w.custom_minimum_size = ZONE_CARD
		w.size = ZONE_CARD
		w.setup(ui._card_info(list[i]), "none", true)
		w.tooltip_text = str(db().cards[list[i]]["name"]) + "\nClick to take it out."
		w.set_meta("zoom_card", list[i])
		w.pressed.connect(take_out.bind(side, zone, i))
		flow.add_child(w)
	# UI pass 68: the free places show as faint card outlines (the first with a +), so an empty zone reads as a board
	# or a hand waiting for cards instead of a box saying "Empty"; a click on one aims the picker here.
	for i in range(ghost_count(list.size())):
		var g = ZoneSlot.new()
		g.name = "ZoneSlot_%s_%s_%d" % [side, zone, i]
		g.plus = i == 0
		g.lit = on
		g.custom_minimum_size = ZONE_CARD
		g.tooltip_text = ("Click to add cards to the %s here" % ZONE_WORDS[zone].to_lower()) + (" (drawn at the start)" if zone == "hand" else "")
		g.pressed.connect(set_target.bind(side, zone))
		flow.add_child(g)

# Free places drawn in a zone: up to ZONE_PLACES together with its cards (one row beside the cards; the count in the
# heading says the real limit).
const ZONE_PLACES = 6
static func ghost_count(cards: int) -> int:
	return max(0, ZONE_PLACES - cards)

# A free card place: a faint rounded outline, gold while its zone is the one being filled; the first shows a +.
class ZoneSlot extends Button:
	var plus = false
	var lit = false
	func _init():
		flat = true
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	func _draw():
		var box = StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.03)
		box.border_color = Color("#f0d58a", 0.45) if lit else Color(0.75, 0.8, 0.95, 0.22)
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		box.corner_detail = 1
		draw_style_box(box, Rect2(Vector2.ZERO, size).grow(-1))
		if plus:
			var c = size / 2.0
			var col = Color("#f0d58a", 0.8) if lit else Color(0.75, 0.8, 0.95, 0.45)
			draw_line(c - Vector2(9, 0), c + Vector2(9, 0), col, 2.0)
			draw_line(c - Vector2(0, 9), c + Vector2(0, 9), col, 2.0)

# The card picker: search, cost chips and the matching cards (PICK_MAX at most). A click adds to the target zone.
func _picker(body):
	var panel = PanelContainer.new()
	panel.name = "Picker"
	panel.custom_minimum_size.x = PICKER_W
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	body.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var aim = ui._add_label(v, "Adding to: %s - %s" % ["Player 1" if target[0] == "player" else "Player 2", ZONE_WORDS[target[1]]], 13, UITheme.GOLD_BRIGHT)
	aim.name = "AddingTo"
	var find = LineEdit.new()
	find.name = "PickerSearch"
	find.placeholder_text = "Search names and rules"
	find.text = find_text
	find.clear_button_enabled = true
	find.text_submitted.connect(func(t): find_text = t; show())
	find.text_changed.connect(func(t): if t == "": find_text = ""; show())
	v.add_child(find)
	var costs = HFlowContainer.new()
	costs.add_theme_constant_override("h_separation", 4)
	v.add_child(costs)
	for i in range(8):
		var b = ui._add_button(costs, "7+" if i == 7 else str(i), func():
			if find_costs.has(i):
				find_costs.erase(i)
			else:
				find_costs.append(i)
			show())
		b.add_theme_font_override("font", ThemeDB.fallback_font)
		b.add_theme_font_size_override("font_size", 12)
		UITheme.chip(b, find_costs.has(i))
		b.custom_minimum_size = Vector2(30, 26)
	var ids = pick_ids()
	var count = ui._add_label(v, "%d cards%s" % [ids.size(), "" if target[1] != "board" else " (units and landmarks)"], 11, UITheme.FAINT)
	count.name = "PickerCount"
	var scroll = ScrollContainer.new()
	scroll.name = "PickerScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var flow = HFlowContainer.new()
	flow.name = "PickerCards"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	scroll.add_child(flow)
	var full = config[target[0]].get(target[1], []).size() >= int(LIMITS[target[1]])
	for id in ids.slice(0, PICK_MAX):
		var w = ui.CardWidget.new()
		w.custom_minimum_size = PICK_CARD
		w.size = PICK_CARD
		w.setup(ui._card_info(id), "none" if full else "playable", false)
		w.tooltip_text = str(db().cards[id]["name"]) + ("\nThis zone is full." if full else "\nClick to add it.")
		w.set_meta("zoom_card", id)
		w.pressed.connect(func(): add_picked(id))
		flow.add_child(w)
	if ids.size() > PICK_MAX:
		ui._add_label(v, "Showing %d of %d. Search or pick a cost to find the rest." % [PICK_MAX, ids.size()], 11, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _row(v, label):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var l = ui._add_label(row, label, 13, UITheme.DIM)
	l.custom_minimum_size.x = 220
	return row

func _pick(v, label, ids, current, on_pick, name_of):
	var row = _row(v, label)
	row.add_child(_option(ids, current, on_pick, name_of))

# A drop-down of ids shown by name; an id that is gone (its pack was disabled or deleted) gives way to the first.
func _option(ids, current, on_pick, name_of) -> OptionButton:
	var pick = OptionButton.new()
	pick.fit_to_longest_item = false
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.add_theme_font_override("font", ThemeDB.fallback_font)
	for i in range(ids.size()):
		pick.add_item(name_of.call(ids[i]))
		pick.set_item_metadata(i, ids[i])
	pick.select(max(0, ids.find(current)))
	if str(current) != "" and not ids.has(current) and not ids.is_empty():
		on_pick.call(ids[0])   # the picked entry is gone (its pack was disabled or deleted): use what is shown
	pick.item_selected.connect(func(i): on_pick.call(pick.get_item_metadata(i)))
	return pick

func _list(v, label, s, key, ids, name_of, limit):
	var list = s.get(key, [])
	s[key] = list
	# Drop picks whose content is gone (a pack was disabled or deleted since they were chosen).
	for i in range(list.size() - 1, -1, -1):
		if not ids.has(list[i]):
			list.remove_at(i)
	var row = _row(v, label)
	var names = []
	for id in list:
		names.append(name_of.call(id))
	var shown = ui._add_label(row, ", ".join(PackedStringArray(names)) if not names.is_empty() else "(none)", 12)
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not list.is_empty():
		ui._add_button(row, "Clear", func(): list.clear(); show()).custom_minimum_size = Vector2(60, 30)
	var add_row = _row(v, "")
	var pick = OptionButton.new()
	pick.fit_to_longest_item = false
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.add_theme_font_override("font", ThemeDB.fallback_font)
	pick.add_item("(add one)")
	pick.set_item_metadata(0, "")
	# The choices (every card, or every power and relic: over a thousand) are added when the list first opens:
	# six such lists filled at once made the Battle lab slow to open.
	var fill = func():
		if pick.item_count > 1:
			return
		for id in ids:
			pick.add_item(name_of.call(id))
			pick.set_item_metadata(pick.item_count - 1, id)
	pick.get_popup().about_to_popup.connect(fill)
	pick.set_meta("fill", fill)   # tools that pick by index fill it first
	pick.item_selected.connect(func(i):
		var id = pick.get_item_metadata(i)
		if id != "" and list.size() < limit:
			list.append(id)
			show())
	pick.disabled = list.size() >= limit
	add_row.add_child(pick)
