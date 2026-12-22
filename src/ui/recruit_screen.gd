extends RefCounted
# "Loot or loyalty": the page after a beaten elite, before its reward choice (rules: src/adventure/recruits.gd). On one
# side what the elite was guarding (the choices the reward page would open with), on the other the elite's captain as the
# card that would join your deck, with the power it brings. Two buttons in the footer: TAKE THE LOOT opens the usual
# reward page, RECRUIT adds the card and goes on. RewardScreens.show_reward opens it while the offer holds a recruit.
# `host` is the AdventureScreens, `ui` the running main.gd.
const Host = preload("res://src/ui/adventure_screens.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")

const PANEL_MAX_W = 660.0
const SIDE_MAX_H = 470.0
const GROW_MAX = 1.4         # a roomy PC page (1920x1080) draws both sides and their words this much bigger
const GAP = 16.0
const PAD = 14.0
const HEAD_H = 34.0          # a side's heading over its contents
const PC_TITLE_ROOM = 44.0   # the page's big title and line are a little taller than the reward page's
const QUOTE_FROM = 300.0     # the captain's words only where a side is this tall

var ui
var host:
	get: return ui.adventure_ui
var grow = 1.0
var card = null              # the captain's card on the page (it flies to your deck when it joins)

func _init(screens):
	ui = screens.ui

func show():
	var offer = host.run().state["offer"]
	var recruit = Recruits.offered(host.run())
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var side_phone = phone and not upright
	var page = host._layout("Loot or loyalty", true)[0]
	var above = Control.new()
	above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(above)
	var gold = int(offer.get("gold_won", 0))
	var line = "Take what %s guarded, or let its captain join your deck." % recruit["name"]
	if not side_phone:
		var big = ui._add_label(page, "LOOT OR LOYALTY", 22 if phone else 30)
		big.name = "RecruitTitle"
		UITheme.heading(big, 22 if phone else 30, UITheme.GOLD_BRIGHT, 2 if upright else 6, 700)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if gold > 0:
		line += " The %d gold is yours either way." % gold
	var head = ui._add_label(page, line, 14 if phone else 17, ui.PROMPT_COLOR)
	head.name = "RecruitPrompt"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var room = host.reward_room()
	if side_phone:
		room.y += 20.0   # one line over the sides, and no big title
	else:
		room.y -= PC_TITLE_ROOM
	var sides = VBoxContainer.new() if upright else HBoxContainer.new()
	sides.name = "RecruitSides"
	sides.alignment = BoxContainer.ALIGNMENT_CENTER
	sides.add_theme_constant_override("separation", int(GAP))
	page.add_child(sides)
	grow = 1.0 if phone else clamp(min(room.y / SIDE_MAX_H, (room.x - GAP) / (PANEL_MAX_W * 2.0)), 1.0, GROW_MAX)
	var side = Vector2(min(PANEL_MAX_W * grow, room.x if upright else (room.x - GAP) / 2.0), min((room.y - GAP) / 2.0, 440.0) if upright else min(room.y, SIDE_MAX_H * grow)).floor()
	_loot_side(sides, offer, side)
	_recruit_side(sides, recruit, side)
	var row = HBoxContainer.new()
	row.name = "RecruitButtons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	host.page_footer().add_child(row)
	var button = Vector2(min(260.0, (room.x - 16.0) / 2.0) if upright else 300.0, 56 if phone else 48)
	if not upright:   # each button under the middle of its side
		row.add_theme_constant_override("separation", int(max(16.0, side.x + GAP - button.x)))
	var loot = UITheme.pick(ui._add_button(row, "TAKE THE LOOT", _take_loot))
	loot.name = "TakeLoot"
	loot.custom_minimum_size = button
	loot.tooltip_text = "Its captain walks away, and you choose from the loot as usual"
	var join = UITheme.pick(ui._add_button(row, "RECRUIT", _recruit))
	join.name = "RecruitElite"
	join.custom_minimum_size = button
	join.tooltip_text = "One copy of this card joins your deck for the rest of this adventure. The loot is left behind"
	var below = Control.new()
	below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(below)
	ui.render_count += 1

# A glass panel of exactly `side` with its heading; returns the control its contents go in and their size.
func _panel(parent, node_name, title, colour, side: Vector2) -> Array:
	var panel = PanelContainer.new()
	panel.name = node_name
	var look = UITheme.glass()
	look.border_color = Color(colour, 0.6)
	look.set_content_margin_all(PAD)
	panel.add_theme_stylebox_override("panel", look)
	panel.custom_minimum_size = side
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head = ui._add_label(col, title, 15 if UITheme.phone_pages else _pt(17))
	UITheme.heading(head, 15 if UITheme.phone_pages else _pt(17), colour, 2, 700)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return [col, side - Vector2(PAD * 2.0, PAD * 2.0 + HEAD_H * grow)]

# What the reward page would open with, a row each: picture, name, rarity and rule.
func _loot_side(parent, offer, side: Vector2):
	var options = offer["options"]
	var parts = _panel(parent, "LootSide", "ITS LOOT: CHOOSE 1 OF %d" % options.size() if options.size() > 1 else "ITS LOOT", UITheme.GOLD_BRIGHT, side)
	var inner = parts[1]
	var n = max(1, options.size())
	var row_h = floor(min((inner.y - 8.0 * (n - 1)) / n, 124.0 * grow))
	var icon = min(row_h - 8.0, 76.0 * grow)
	for id in options:
		var info = host.power_info(id)
		var rarity = str(host._rewards_part().reward_rarity(offer["kind"], id))
		var tone = RewardFeel.RARITY_COLORS.get(rarity, RewardFeel.RARITY_COLORS["common"])
		var row = HBoxContainer.new()
		row.name = "LootRow"
		row.add_theme_constant_override("separation", 12)
		row.custom_minimum_size = Vector2(inner.x, row_h)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.set_meta("ref_source", id)
		host._hover(row, host.power_face(id))
		parts[0].add_child(row)
		var disc = AdventureFeel.PowerIcon.new().setup(str(info.get("art_file", "")), tone, icon)
		disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(disc)
		_words(row, str(info["name"]), rarity, tone, str(info["text"]), Vector2(inner.x - icon - 12.0, row_h))

# A name with its rarity over a rule, kept inside `box` (the rest of a long rule is in the hover panel).
func _words(parent, title, rarity, tone, text, box: Vector2):
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	col.custom_minimum_size.x = box.x
	parent.add_child(col)
	var nm = ui._add_label(col, title.to_upper(), _pt(14))
	UITheme.heading(nm, _pt(14), tone, 1, 700)
	nm.name = "PowerName"
	nm.text += "   " + rarity.to_upper() if rarity != "" else ""
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.custom_minimum_size.x = box.x
	var size = 14 if UITheme.phone_pages else _pt(15)
	var words = ui._add_label(col, text, size, UITheme.TEXT)
	words.name = "PowerText"
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = box.x
	words.max_lines_visible = max(1, int((box.y - UITheme.fs(_pt(14)) * 1.5) / (UITheme.fs(size) * 1.45)))
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS

# The captain: its card, and beside it the power it brings, what it costs and what it says.
func _recruit_side(parent, recruit, side: Vector2):
	var db = host.db()
	var parts = _panel(parent, "RecruitSide", "ITS CAPTAIN: JOINS YOUR DECK", Recruits.COLOR, side)
	var inner = parts[1]
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts[0].add_child(row)
	var h = min(inner.y, Host.REWARD_CARD.y * (inner.x * 0.46 / Host.REWARD_CARD.x))
	var card_size = (Host.REWARD_CARD * h / Host.REWARD_CARD.y).floor()
	var id = recruit["card"]
	var info = ui._card_info(id)
	var detail = Host.CardView.card_info(db, id)
	card = ui._card_widget(row, info, "playable", card_size, false, func(): ui.open_card_zoom(info), detail)
	card.name = "RecruitCard"
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._hover(card, detail)
	var room = Vector2(inner.x - card_size.x - 14.0, inner.y)
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size.x = room.x
	row.add_child(col)
	var power = db.powers[recruit["power"]]
	var quote = inner.y >= QUOTE_FROM
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.set_meta("ref_source", recruit["power"])
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	col.add_child(top)
	var icon = 60.0 * grow
	top.add_child(AdventureFeel.PowerIcon.new().setup(Host.ArtFolder.find("powers", recruit["power"]), Recruits.COLOR, icon))
	_words(top, str(power["name"]), "", Recruits.COLOR, Recruits.words(power), Vector2(room.x - icon - 10.0, room.y - (150.0 if quote else 84.0) * grow))
	var rank = Recruits.RANKS[Recruits.rank_of(id)]
	_note(col, "Costs %d less and has +%d|+%d. You draw a recruit by Round 3." % [rank["cost"], rank["stats"], rank["stats"]], UITheme.DIM, room.x)
	if quote:
		var said = _note(col, "\u201c%s\u201d" % Recruits.line(Recruits.LINES, id + str(host.run().state.get("seed", 0))), UITheme.GOLD, room.x)
		said.name = "RecruitQuote"

# A letter size on this page.
func _pt(size) -> int:
	return int(round(size * grow))

func _note(parent, text, colour, width):
	var l = ui._add_label(parent, text, _pt(14), colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l

func _take_loot():
	ui.sfx("click")
	host.run().leave_recruit()
	ui.save_run()
	ui.show_run()

func _recruit():
	ui.sfx("reward")
	var flying = RewardFeel.take_away(ui, card)
	host.run().recruit_elite()
	ui.save_run()
	ui.show_run()
	if flying != null:
		RewardFeel.fly_home(ui, flying)
