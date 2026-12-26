extends RefCounted
# The reward choice (cards, powers, relics, items, support champions, boss loot) and draft pages. Split out of
# src/ui/adventure_screens.gd (refactor, 2026-12-11); AdventureScreens loads it on first use and forwards its calls
# here. `host` is the AdventureScreens, `ui` the running main.gd; AdventureScreens' constants and inner classes are
# read as Host.<NAME>.
const Host = preload("res://src/ui/adventure_screens.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const ManaCurve = preload("res://src/ui/mana_curve.gd")
const UltimateUI = preload("res://src/ui/ultimate_ui.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RECRUIT_SCREEN = "res://src/ui/recruit_screen.gd"
const RiskUI = preload("res://src/ui/risk_ui.gd")
const HAUL_SCREEN = "res://src/ui/haul_screen.gd"

var ui
var risk_page = null   # the page of "Risk it for more", kept while it shows for the same reason as the next one
var haul_page = null   # a heist's loot page (it answers its own buttons, so it is kept while it shows)
var host:
	get: return ui.adventure_ui

func _init(screens):
	ui = screens.ui

# ---------- reward choice ----------
const Chest = preload("res://src/ui/drama/reward_chest.gd")
var _chest_at = ""   # the stop whose chest has been opened

func show_reward():
	if not Recruits.offered(host.run()).is_empty():   # a beaten elite: its loot, or the elite itself
		load(RECRUIT_SCREEN).new(host).show()
		return
	var offer = host.run().state["offer"]
	if offer["kind"] == "haul":   # a heist's loot (src/adventure/heist.gd)
		haul_page = load(HAUL_SCREEN).new(host)
		haul_page.show()
		return
	if host.risking and RiskUI.RiskIt.can(host.run()):   # "Risk it for more": the page before the harder battle
		risk_page = RiskUI.new(host)
		risk_page.show()
		return
	host.risking = false
	host.reward_pick = -1
	var kinds = {"card": "Choose a card", "power": "Choose a power", "item": "Choose an item", "upgrade": "Choose an upgrade", "relic": "Choose a relic",
		"champion": "Choose a support champion", "loot": "Boss loot", "ultimate": "Your Ultimate grows"}
	# sideways phones (pass 61): the page is short, so what to do goes in the title bar and the gold sits on the
	# prompt's line; the big title and the gold line were 56 px the cards had to give up
	var side_phone = Host.UITheme.phone_pages and not Host.UITheme.upright
	var twice = RiskUI.doubled_text(offer)   # a risk that paid off (src/adventure/risk_it.gd)
	if twice != "":
		kinds[offer["kind"]] = "%s. %s" % [twice, kinds.get(offer["kind"], "Choose a reward")]
	var parts = host._layout(kinds.get(offer["kind"], "Reward") if side_phone else "Reward", true)
	var main = parts[0]
	if ui.backdrop != null:
		ui.backdrop.set_mood("reward")   # a win: the land shows brighter behind the choices
	var is_card = offer["kind"] in ["card", "loot"]
	var prompts = {"card": "%d copies join your deck. Units come with an item." % Host.AdventureRunScript.CARD_COPIES, "power": "It lasts for the rest of this adventure.",
		"item": "It stays on that card for the rest of this adventure.",
		"upgrade": "It stays on that card for the rest of this adventure.",
		"relic": "It goes to your inventory when the adventure ends.",
		"champion": "Their card and signature cards join your deck.",
		"loot": "Boss treasure! Pick one to keep in your Treasure Vault for good. Carry one treasure into each adventure from a champion's Relics tab; one you own already gains a free level."}
	if offer["kind"] == "ultimate":
		prompts["ultimate"] = "Choose what it gains for the rest of this adventure."
	if offer["kind"] == "item" and offer.get("target", "") == "champion":
		prompts["item"] = "For one of your champions. It stays on that card for the rest of this adventure."
	if offer["kind"] == "champion" and not offer.get("support_items", {}).is_empty():
		prompts["champion"] = "Their card and signature cards join your deck, armed with items."
	if offer.get("pool", "") == Host.RoadRival.POOL:
		prompts["power"] = "Take one of your rival's powers for the rest of this adventure."
	if offer.get("pool", "") == Host.Echoes.POOL:
		prompts["power"] = "Your Echo fades. Take back one of the powers that run was won with."
	# Full-screen rewards (PoC feel, part 6): the choices have the whole page, big and centred, under a large title,
	# with Reroll and Skip under them; the run panel waits behind the DECK button.
	var above = Control.new()
	above.name = "RewardAbove"
	above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(above)
	var panel = PanelContainer.new()
	panel.name = "RewardPanel"
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	main.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	main = box
	var title_size = 22 if Host.UITheme.phone else 30   # phones: the choices need the height more than the title
	var big = ui._add_label(box, kinds.get(offer["kind"], "Choose a reward").to_upper(), title_size)
	big.name = "RewardTitle"
	Host.UITheme.heading(big, title_size, Host.UITheme.GOLD_BRIGHT, 6 if not Host.UITheme.upright else 2, 700)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Host.UITheme.upright:   # 600 wide: a long title takes two lines
		big.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	big.visible = not side_phone   # (the title bar says it there)
	if offer["kind"] == "upgrade" and offer["options"].any(func(o): return Host.AdventureRunScript.upgrade_versions(o).size() > 1):
		prompts["upgrade"] = "Choose a card and one of its upgraded versions. It stays on that card for the rest of this adventure."
	var ult_h = _ultimate_row(main) if offer["kind"] == "ultimate" else 0.0
	var head = ui._add_label(main, prompts.get(offer["kind"], "Choose a reward."), 14 if Host.UITheme.phone else 17, ui.PROMPT_COLOR)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var room = reward_room()
	room.y -= ult_h
	var font = head.get_theme_font("font")
	var gold_text = "You also receive +%d gold" % int(offer.get("gold_won", 0))
	var prompt_row = main
	if side_phone and int(offer.get("gold_won", 0)) > 0 and font != null:
		var fsize = head.get_theme_font_size("font_size")
		if font.get_string_size(head.text + gold_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x + 14.0 <= room.x:
			prompt_row = HBoxContainer.new()   # one line: the prompt, then the gold
			prompt_row.name = "RewardPromptRow"
			prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
			prompt_row.add_theme_constant_override("separation", 14)
			main.add_child(prompt_row)
			head.reparent(prompt_row, false)
			head.autowrap_mode = TextServer.AUTOWRAP_OFF
	if int(offer.get("gold_won", 0)) > 0:
		# PoC: the battle's gold is named on its reward page
		var gl = ui._add_label(prompt_row, gold_text, 14 if Host.UITheme.phone else 16, Host.UITheme.GOLD_BRIGHT)
		gl.name = "RewardGoldLine"
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap = Control.new()
	gap.custom_minimum_size.y = 4 if Host.UITheme.phone else 14
	main.add_child(gap)
	if offer["kind"] == "champion":
		gap.custom_minimum_size.y = 6
	# The choices are drawn as large as the page allows (0.37: three support champions, or three upgrades with two
	# versions each, were taller or wider than a phone's page and took Reroll and Skip off the screen with them).
	if side_phone:
		room.y += SIDEWAYS_TITLE_ROOM   # the big title is in the bar
	if int(offer.get("gold_won", 0)) > 0 and prompt_row == main:
		room.y -= 26   # the gold line
	if Host.UITheme.phone and is_card and offer["options"].any(func(o): return host.run().offer_unit_item(o) != ""):
		# phones: the item lines under unit cards wrap, and a fit measures wrapped words short (sideways phones have
		# the width for one-line names, which pass 9 measured at 30 px)
		var roomy = _reward_grid(offer) == 2 and not host.run().state.has("guided")   # (upright two a row: names fit one line)
		room.y -= (30 if roomy else 60) if Host.UITheme.upright else (8 if Host.UITheme.phone_pages and is_card else 30)   # (sideways cards: one-line names, below)
	if prompt_row == main and font != null and font.get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head.get_theme_font_size("font_size")).x > room.x:
		room.y -= 28   # the prompt takes a second line
	# the line that says why a choice suits your deck stands under cards, powers and relics (src/ui/reward_helper.gd)
	var why_h = why_gap() + host.helper().height(1 if side_phone or _reward_grid(offer) == 1 else 2) if host.helper().on() and offer["kind"] in ["card", "loot", "power", "relic"] else 0.0
	if why_h > 0.0 and side_phone:
		room.y += SIDEWAYS_WHY_ROOM - (12.0 if Host.RewardFeel.uses_medallion(offer["kind"]) else 0.0)   # (powers and relics have no stat gems reaching under them)
	var base = Host.RewardFeel.MEDALLION if Host.RewardFeel.uses_medallion(offer["kind"]) else Host.REWARD_CARD
	if _reward_grid(offer) > 0:   # upright: two (or one) a row, each with its share of the width and height
		var per_row = _reward_grid(offer)
		var rows = ceili(offer["options"].size() / float(per_row))
		# each row's cards carry their item line under them (a grid's size is not known before layout, so the fit
		# below cannot see it: a 16:9 upright phone's two rows ran 35 px past the page, UI pass 74)
		var line = UPRIGHT_ITEM_LINE if is_card and rows > 1 and offer["options"].any(func(o): return host.run().offer_unit_item(o) != "") else 0.0
		host.reward_grow = Host.RewardFeel.grow(offer["kind"], per_row, Vector2(room.x, (room.y - 12.0 * (rows - 1)) / rows - line - why_h), base, 0.8 if is_card and why_h > 0.0 else 1.0)
	else:
		host.reward_grow = Host.RewardFeel.grow(offer["kind"], offer["options"].size(), room - Vector2(0, why_h), base)
	var why_item = 8.0 + host.helper().height(1) if host.helper().on() else 0.0   # on an item's plate, in an upgrade's panel
	if offer["kind"] == "upgrade" and _reward_grid(offer) == 0 and not offer["options"].is_empty():
		host.reward_grow = upgrade_grow(offer["options"], room - Vector2(0, why_item))
	if offer["kind"] == "item" and _items_beside(offer["options"].size()):   # the card grows like a card reward, its words keep their room
		var n = offer["options"].size()
		var rows = 1
		if _reward_grid(offer) > 0:   # upright: one card and its words a row
			n = _reward_grid(offer)
			rows = ceili(offer["options"].size() / float(n))
		var words = item_plate_w(offer["options"].size()) + 10.0
		host.reward_grow = Host.RewardFeel.grow("card", n, Vector2(room.x - n * words, (room.y - 12.0 * (rows - 1)) / rows), base)
	elif offer["kind"] == "item":
		host.reward_grow = Host.RewardFeel.grow("card", offer["options"].size(), Vector2(room.x, room.y - ITEM_PLATE_UNDER_H - why_item), base)
	# the phone canvas draws everything a third bigger, so a reward may shrink further there and still read as well
	var fit = host._fit_row(func(scale, wrap): return _build_reward_row(main, offer, scale, wrap), room, Host.REWARD_SCALE_MIN * (0.8 if Host.UITheme.phone else 1.0))
	host.reward_scale = fit[1]
	var faces = host._reward_faces
	_reveal_rewards(offer, faces)
	# the buttons sit in the page's footer beside the champion chip (PoC: SELECT at the foot of the page), where the
	# choices' scroll list can never move them off the screen
	var skip_row = HBoxContainer.new()
	skip_row.name = "RewardButtons"
	skip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	skip_row.add_theme_constant_override("separation", 16)
	host.page_footer().add_child(skip_row)
	var left = int(host.run().state.get("rerolls", 0))
	# PoC's foot (2026-12-08): SELECT takes the chosen one, REROLLS n beside it, Skip smaller
	var sel = Host.UITheme.primary(ui._add_button(skip_row, "SELECT", host.take_selected_reward))
	sel.name = "RewardSelect"
	sel.custom_minimum_size = Vector2(220, 56 if Host.UITheme.phone_pages else 48)
	sel.disabled = true
	sel.tooltip_text = "Tap a choice, then Select (or tap it again)"
	sel.visible = not host.run().state.has("guided")
	host.reward_select = sel
	var rb = ui._add_button(skip_row, "REROLLS %d" % left, _on_reroll)
	rb.name = "RewardReroll"
	rb.custom_minimum_size.x = 160
	rb.disabled = host.run().why_cannot_reroll() != ""
	rb.visible = offer["kind"] != "ultimate"
	rb.tooltip_text = "Spend a reroll for new choices. Champion levels give rerolls."
	var risk = RiskUI.button(host, skip_row)
	var sk = ui._add_button(skip_row, "Skip", host._on_reward.bind(-1))
	sk.custom_minimum_size.x = 120
	sk.flat = true
	if Host.UITheme.upright and Host.UITheme.phone_pages:   # 600 wide: the three share the row
		skip_row.add_theme_constant_override("separation", 8)
		sel.custom_minimum_size.x = 170
		rb.custom_minimum_size.x = 130
		sk.custom_minimum_size.x = 80
		if risk != null:   # four of them
			sel.custom_minimum_size.x = 130
			risk.custom_minimum_size.x = 100
			sk.custom_minimum_size.x = 60
	if ui.girlfriend_on() and not offer["options"].is_empty():   # Girlfriend mode: Posy picks for you
		var pick = ui._add_button(skip_row, "Pick for me ♥", pick_for_me)
		pick.name = "PickForMe"
		pick.custom_minimum_size.x = 180
		pick.tooltip_text = "Let Posy choose. She likes the rarest one."
	var below = Control.new()
	below.name = "RewardBelow"
	below.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parts[0].add_child(below)
	ui.render_count += 1

# Your Ultimate as it is now, over what it may gain: its round button and its words. Returns the height it takes.
func _ultimate_row(box) -> float:
	var u = host.run().my_ultimate()
	var side_phone = Host.UITheme.phone_pages and not Host.UITheme.upright
	var d = 76.0 if side_phone else 120.0
	var row = HBoxContainer.new()
	row.name = "UltimateNow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var shown = u.duplicate()
	shown["points"] = u["need"]
	shown["used"] = false
	var m = UltimateUI.Meter.new().setup(shown, host.db().art_file(str(u.get("card", ""))), true, false, d)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(m)
	var words = VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.custom_minimum_size.x = min(560.0, reward_room().x - d - 24.0)
	row.add_child(words)
	var name = ui._add_label(words, u["name"], 22)
	Host.UITheme.heading(name, 22, Color("#efe6d6"), 1, 700)
	ui._add_label(words, u["text"], 14 if Host.UITheme.phone else 16)
	return d + 6.0

# The room the reward choices have: Vector2(width, height), beside the run panel.
func reward_room() -> Vector2:
	var m = ui.edge_margins
	var page_h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 600 else 800.0
	var w = ui._content_w() - Host.UITheme.glass().get_minimum_size().x - host.run_panel_room()
	var h = page_h - m[1] - m[3] - Host.REWARD_PAGE_REST - (Host.PHONE_REWARD_REST + Host.PHONE_CHIP_REST if Host.UITheme.phone else 0) - (36 if ui.message != "" else 0)
	if Host.UITheme.phone_pages and not Host.UITheme.upright:
		# a sideways phone page has no run panel, map hint or second title row: the PC sum left the cards a third of
		# the page and drew them at half size (UI pass 2026-12-11); its real rest is the title bar, the two prompt
		# lines and the footer
		h = page_h - m[1] - m[3] - SIDEWAYS_PHONE_REST - (36 if ui.message != "" else 0)
	return Vector2(max(w, 200.0), max(h, 200.0))

# An item reward's plate stands beside its card on phones (upright: one a row) and under it on PC, where the page has
# the height, and on a sideways phone with more choices than fit beside each other (four, or a 16:9 phone's three).
func _items_beside(n: int) -> bool:
	if Host.UITheme.phone_pages and not Host.UITheme.upright:
		return reward_room().x >= n * ITEM_PAIR_MIN
	return Host.UITheme.phone_pages

# How much bigger than its usual size an upgrade's card may be drawn: every version of every card in one row.
func upgrade_grow(options: Array, room: Vector2) -> float:
	var cards = 0
	for o in options:
		cards += Host.AdventureRunScript.upgrade_versions(o).size()
	var n = options.size()
	var by_w = (room.x - 18.0 * (n - 1) - 28.0 * n - 10.0 * (cards - n) - 6.0) / (cards * Host.UPGRADE_CARD.x)
	return clampf(min(by_w, (room.y - UPGRADE_WORDS_H) / Host.UPGRADE_CARD.y), 1.0, Host.RewardFeel.GROW_MAX)

const UPGRADE_WORDS_H = 104.0   # an upgrade's name and words under its card, and the panel's edges
# How wide the plate beside (or under) an item's card is, with `n` of them in a row.
func item_plate_w(n: int) -> float:
	return Host.ITEM_WORDS_W if _items_beside(n) else clampf(round(reward_room().x / n) - 34.0, Host.ITEM_WORDS_W, ITEM_PLATE_MOST)

const ITEM_PLATE_MOST = 310.0
const ITEM_PLATE_UNDER_H = 136.0   # what a plate under its card takes of the page's height
const UPRIGHT_ITEM_LINE = 24.0   # an upright reward card's item line, beyond what the page's rest already counts
const WIDE_MEDALLION_W = 560.0              # an upright power/relic row at its widest
const WIDE_MEDALLION_H = Vector2(150, 210)   # and its height: at least, at most
const WIDE_BESIDE_MIN = 330.0   # a sideways phone's power or relic, disc and words beside each other: at the least and most
const WIDE_BESIDE_MOST = 430.0
func side_by_side(n: int, gap: float) -> bool:
	return Host.UITheme.phone_pages and not Host.UITheme.upright and (reward_room().x - gap * (n - 1)) / n >= WIDE_BESIDE_MIN

const ITEM_PAIR_MIN = 380.0   # a sideways phone's item reward: card, gap and words beside it, at the least

const SIDEWAYS_PHONE_REST = 252.0   # title bar 84, the title and prompt 66, footer 76, gaps
const SIDEWAYS_WHY_ROOM = 26.0     # what the page still has free for the reward helper's line (the cards keep their size)
const SIDEWAYS_TITLE_ROOM = 30.0   # a sideways phone's reward page names the choice in its title bar, not over the cards

# The row of choices of a reward at `scale`; the cards that the reveal flips are left in _reward_faces.
# Upright (600 wide): three or four choices sit two a row in a grid (a row of four was a strip of tiny
# medallions with one line of words each); 0 = one row as before.
func _reward_grid(offer) -> int:
	if not (Host.UITheme.upright and Host.UITheme.phone_pages):
		return 0
	if Host.RewardFeel.uses_medallion(offer["kind"]) and offer["options"].size() >= 2:
		return 1   # powers and relics: one wide medallion a row, its words beside the disc (UI pass 73)
	if offer["kind"] in ["champion", "upgrade", "item"] and offer["options"].size() >= 2:
		return 1   # (support champions and upgrades with their versions are wide: one a row)
	return 2 if offer["options"].size() >= 3 else 0

func _build_reward_row(parent, offer, scale, wrap):
	var row = HFlowContainer.new() if wrap else HBoxContainer.new()
	var centre_last = false
	if _reward_grid(offer) > 0:
		row = GridContainer.new()
		row.columns = _reward_grid(offer)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		wrap = true   # (the h_ and v_separation below)
		if row.columns == 2 and offer["options"].size() % 2 == 1:
			# an odd one out sits in the middle of its row, not under the left card (UI pass 14): a flow two
			# choices wide, centred
			row.free()
			row = HFlowContainer.new()
			row.alignment = FlowContainer.ALIGNMENT_CENTER
			row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			centre_last = true
	else:
		row.alignment = FlowContainer.ALIGNMENT_CENTER if wrap else BoxContainer.ALIGNMENT_CENTER
	row.name = "RewardRow"
	var gap = 34
	if offer["kind"] == "champion":
		gap = 16
	elif offer["kind"] == "upgrade" and offer["options"].any(func(o): return Host.AdventureRunScript.upgrade_versions(o).size() > 1):
		gap = 18
	gap = int(round(gap * lerp(0.4, 1.0, clamp(inverse_lerp(Host.REWARD_SCALE_MIN, 1.0, scale), 0.0, 1.0))))
	if wrap:
		row.add_theme_constant_override("h_separation", gap)
		row.add_theme_constant_override("v_separation", 12)
	else:
		row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	var is_card = offer["kind"] in ["card", "loot"]
	var card = (Host.REWARD_CARD * scale * host.reward_grow).round()
	var faces = []
	host.last_support_panels = []
	# sideways phones: up to 100 px more for an item line's name, as far as the page's width allows (a guided run's
	# page shares the width with its guide)
	var n_opts = max(1, offer["options"].size())
	var name_room = clamp((reward_room().x - n_opts * card.x - (n_opts - 1) * gap) / n_opts, 0.0, 100.0)
	var why_letters = 0 if Host.UITheme.phone_pages else int(round(14 * clamp(host.reward_grow, 1.0, 1.3)))   # (PC: they grow with the card)
	if Host.RewardFeel.uses_medallion(offer["kind"]):
		var box = (Host.RewardFeel.MEDALLION * scale * host.reward_grow).round()
		var wide = _reward_grid(offer) == 1
		var says = offer["options"].map(func(o): return host.helper().reason(offer["kind"], o))
		var helped = says.any(func(r): return not r.is_empty())
		if side_by_side(n_opts, gap):   # a sideways phone: the same plates beside each other (upright words were 9 px letters there)
			var room = reward_room()
			wide = true
			box = Vector2(min((room.x - gap * (n_opts - 1)) / n_opts, WIDE_BESIDE_MOST), clamp(room.y - why_gap() - host.helper().height(2), WIDE_MEDALLION_H.x, WIDE_MEDALLION_H.y) * min(scale, 1.0)).round()
		elif wide:   # upright: a row as wide as the page, a share of the height
			var room = reward_room()
			var n = offer["options"].size()
			var why_h = why_gap() + host.helper().height(1) if helped else 0.0
			box = Vector2(min(room.x - 8.0, WIDE_MEDALLION_W), clamp((room.y - 12.0 * (n - 1)) / n - why_h, WIDE_MEDALLION_H.x, WIDE_MEDALLION_H.y) * min(scale, 1.0)).round()
		for i in range(offer["options"].size()):
			var id = offer["options"][i]
			var m = Host.RewardFeel.PowerMedallion.new().setup(host.power_info(id), reward_rarity(offer["kind"], id), box, wide)
			m.name = "Medallion%d" % i
			m.pressed.connect(host._press_reward.bind(i))
			if offer["kind"] != "ultimate":   # (no content entry: its words say it all)
				m.set_meta("ref_source", id)
			var place = _choice_place(row, i) if helped else row
			place.add_child(m)
			host.helper().add(place, says[i], box.x, host.helper().lines_for(says, box.x, why_letters), why_letters)
			host._hover(m, host.helper().with_words(says[i], host.power_face(id)))
			faces.append(m)
		host._reward_faces = faces
		_two_wide(row, gap, centre_last)
		return row
	var card_says = offer["options"].map(func(o): return _card_reason(offer["kind"], o)) if is_card else []
	var sideways = Host.UITheme.phone_pages and not Host.UITheme.upright
	var why_w = card.x + (name_room if sideways else 0.0)
	var why_lines = host.helper().lines_for(card_says, why_w, why_letters)
	for i in range(offer["options"].size()):
		var id = offer["options"][i]
		if offer["kind"] == "upgrade":
			faces.append(host._upgrade_offer(row, id, i, (Host.UPGRADE_CARD * scale * host.reward_grow).round(), card))
			continue
		if offer["kind"] == "item":
			# upright (one a row): the item's plate takes the rest of the row (UI pass 72)
			var plate_room = reward_room().x - card.x - 10.0 if _reward_grid(offer) == 1 else item_plate_w(n_opts)
			faces.append(host._item_offer(row, id["item"], id["card"], host._press_reward.bind(i), card, plate_room, not _items_beside(n_opts), host.helper().reason("item", id)))
			continue
		if offer["kind"] == "champion":
			faces.append(_support_offer(row, id, int(offer.get("copies", 2)), host._press_reward.bind(i), offer.get("support_items", {}).get(id, []), scale, true))
			continue
		var unit_item = host.run().offer_unit_item(id) if is_card and host.run() != null else ""
		var gild = Host.Gilded.offer_item(host.run(), id) if is_card and host.run() != null else ""
		var info = ui._card_info(arrival(id, unit_item, gild)) if is_card else host.power_info(id)
		var detail = Host.CardView.card_info(host.db(), id) if is_card else host.power_face(id)
		var says = card_says[i] if is_card else {}
		detail = host.helper().with_words(says, detail)
		var fits = synergy_names(id) if is_card and (says.is_empty() or two_walk()) else ""   # (the helper's line says it; with two champions the ribbon says whose card it is)
		if fits != "":
			detail = "Fits %s: %s\n\n%s" % [pair_fit(id, "your synergy"), fits, detail]
		var copies_now = host.run().card_copies(id) if is_card and host.run() != null else 1
		var bonds = host.bond_note(id, copies_now) if is_card else ""
		if bonds != "":
			detail = "%s\n\n%s" % [bonds, detail]
		var note = arrival_note(id, unit_item, gild) if is_card else ""
		if note != "":
			detail = "%s\n\n%s" % [note, detail]
		var holder = row
		if not says.is_empty() or (unit_item != "" and host.db().items.has(unit_item)):
			# PoC (2026-12-08): the item a unit arrives with sits under its card, picture and words
			holder = _choice_place(row, i)
		var b = ui._card_widget(holder, info, "offer", card, false, host._press_reward.bind(i), detail)
		host._hover(b, detail)
		if holder != row:
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # (its item line may be wider than the card)
			host.helper().add(holder, says, why_w, why_lines, why_letters)
			# sideways phones have width to spare and little height: the name takes one line a little wider than
			# its card (UI pass 15)
			if unit_item != "" and host.db().items.has(unit_item):
				_item_line(holder, unit_item, why_w, scale)
		if fits != "":
			_synergy_badge(b, scale, pair_fit(id, "SYNERGY").to_upper())
		if is_card and says.is_empty() and host.bond_tier_up(id, copies_now):
			host._bond_badge(b, scale, (1 if gild != "" else 0) + (1 if fits != "" and card.x >= 130.0 else 0))   # one above the other
		if gild != "":
			host._gilded_badge(b, scale)
		faces.append(b)
	host._reward_faces = faces
	host._settle_labels(row)
	_two_wide(row, gap, centre_last)
	return row

# Between a choice and what is said under it (PC: clear of a card's stat gems).
func why_gap() -> int:
	return 6 if Host.UITheme.phone_pages else 12

# One choice's own column in the row: its card or medallion with what is said about it underneath. The reveal hides
# what stands in it beside the card (RewardReveal.companions).
func _choice_place(row, i) -> VBoxContainer:
	var place = VBoxContainer.new()
	place.name = "RewardChoice%d" % i
	place.add_theme_constant_override("separation", why_gap())
	row.add_child(place)
	return place

# Why an offered card or treasure suits your deck, judged as the card that would arrive.
func _card_reason(kind, id) -> Dictionary:
	var run = host.run()
	if run == null:
		return {}
	return host.helper().reason(kind, id, run.offer_unit_item(id), Host.Gilded.offer_item(run, id))

# The centred two-a-row flow (centre_last above): exactly two of its widest choices wide, so the odd one wraps alone
# and sits in the middle.
static func _two_wide(row, gap, centre_last):
	if not centre_last:
		return
	var widest = 0.0
	for c in row.get_children():
		if c is Control:
			widest = max(widest, c.get_combined_minimum_size().x)
	row.custom_minimum_size.x = 2.0 * widest + gap

# Under a reward card: the item it arrives with as a small picture, its name in its rarity's colour and its words.
func _item_line(parent, item_id, width, scale):
	var it = host.db().items[item_id]
	var line = HBoxContainer.new()
	line.name = "RewardItem"
	line.add_theme_constant_override("separation", 6)
	line.custom_minimum_size.x = width
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.set_meta("ref_source", item_id)
	if Host.UITheme.phone_pages:
		parent.add_child(line)
	else:   # PC (UI pass 49): the words sit on a dark plate, so they read over any painted background
		var plate = PanelContainer.new()
		plate.name = "RewardItemPlate"
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.04, 0.09, 0.72)
		sb.border_color = Color(Host.RARITY_COLORS.get(it.get("rarity", "common"), Host.UITheme.GOLD), 0.35)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.corner_detail = 1
		sb.set_content_margin_all(5)
		sb.content_margin_right = 8
		plate.add_theme_stylebox_override("panel", sb)
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		plate.mouse_filter = Control.MOUSE_FILTER_PASS
		parent.add_child(plate)
		line.custom_minimum_size.x = max(0.0, width - 13.0)
		plate.add_child(line)
	# PC: the line grows with its card on a roomy page (UI pass 29: 12 px words under 1.75x cards)
	var f = 1.0 if Host.UITheme.phone_pages else clamp(host.reward_grow, 1.0, 1.35)
	host.item_icon(line, item_id, int(round(36 * clamp(scale, 0.7, 1.0) * f)))
	var words = VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var nm = ui._add_label(words, str(it["name"]).to_upper(), int(round(12 * f)))
	Host.UITheme.heading(nm, int(round(12 * f)), Host.RARITY_COLORS.get(it.get("rarity", "common"), Host.UITheme.TEXT), 1, 800)
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.custom_minimum_size.x = max(90.0, width - 44.0 * f)
	line.tooltip_text = "%s: %s" % [it["name"], it.get("text", "")]
	nm.tooltip_text = line.tooltip_text
	if Host.UITheme.phone_pages:
		nm.clip_text = false
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # two short lines read better than a cut name
		nm.max_lines_visible = 2
		nm.custom_minimum_size.x = max(nm.custom_minimum_size.x, 120.0)   # one long word per line at most
		return   # phones: the name only (hold it for the words); the card keeps its height
	var tx = ui._add_label(words, str(it.get("text", "")), int(round(11 * f)), Host.UITheme.DIM)
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.max_lines_visible = 2
	tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tx.custom_minimum_size.x = max(60.0, width - 44.0 * f)

# An offered card as it will join the deck: a unit's own reward item (`extra`), the items its copies in the deck
# already wear (items go on every copy) and bonus-star items (Discovery Star) on gained cards.
# `gild`: the Gilded item of a Gilded offer (src/adventure/gilded.gd), shown on the card as its first copy comes.
func arrival(card_id, extra = "", gild = "") -> String:
	if host.run() == null:
		return card_id
	return host.run().arriving_card(card_id, [extra, gild])

# "Arrives with X (text)" for each item an offered card arrives with ("" when none).
func arrival_note(card_id, extra = "", gild = "") -> String:
	var with = arrival(card_id, extra, gild)
	if with == card_id:
		return ""
	var lines = []
	if gild != "" and host.db().items.has(gild):
		lines.append("GILDED: one copy comes in gold foil (%s) and joins your Gilded Collection when the run ends." % str(host.db().items[gild].get("text", "")).trim_prefix("A gold-foil copy: ").trim_suffix("."))
	for it in host.db().items_on(with):
		if it == gild:
			continue
		if not host.db().items_on(card_id).has(it) and host.db().items.has(it):
			lines.append("Arrives with %s: %s" % [host.db().items[it]["name"], host.db().items[it].get("text", "")])
	return "\n".join(PackedStringArray(lines))

# The names of the run's synergy buckets an offered card fits ("" when it fits none).
func synergy_names(card_id) -> String:
	if host.run() == null:
		return ""
	var mine = host.run().run_synergies()
	var names = []
	for sid in Host.Synergies.of_card(host.db(), card_id):
		if mine.has(sid):
			names.append(Host.Synergies.name_of(host.db(), sid))
	return ", ".join(PackedStringArray(names))

func two_walk() -> bool:
	return host.run() != null and Host.PairRun.on(host.run().state)

# With two champions on the road (src/adventure/pair_run.gd) which of them an offered card suits: "Grask", "both", or
# `usual` when there is only one.
func pair_fit(card_id, usual: String) -> String:
	var who = Host.PairRun.suits(host.db(), host.run().state, card_id) if host.run() != null else []
	return usual if who.is_empty() else "both" if who.size() == 2 else Host.PairSynergy.short_name(host.db(), who[0])

# A small gold "SYNERGY" ribbon on the lower rim of an offered card that fits the run's synergy buckets, between its
# Power and Health (clean-up 2026-12-23: at the top it covered the subtype).
func _synergy_badge(widget, scale = 1.0, words = "SYNERGY"):
	var tag = Label.new()
	tag.name = "SynergyBadge"
	tag.text = words
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Host.UITheme.heading(tag, max(9, int(round(11 * scale))), Host.UITheme.GOLD_BRIGHT, 2, 800)
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.02, 0.85)
	st.border_color = Host.UITheme.GOLD_DIM
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 6
	st.content_margin_right = 6
	tag.add_theme_stylebox_override("normal", st)
	widget.add_child(tag)
	var small = widget.custom_minimum_size.x < 130.0   # a little card has no room between its two numbers
	tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP if small else Control.PRESET_CENTER_BOTTOM)
	tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if small:
		tag.offset_top = 8.0
		tag.offset_bottom = 8.0

# The offered cards flip over the first time this offer is shown (again after a reroll, which makes a new offer).
func _reveal_rewards(offer, faces):
	var key = JSON.stringify(offer) + ":" + str(host.run().state.get("floor", 0)) + ":" + str(host.run().state.get("node", ""))
	if key == host.revealed_offer:
		host.last_reveal_plan = []
		return
	var rarities = []
	for id in offer["options"]:
		var gild = offer["kind"] == "card" and Host.Gilded.offer_item(host.run(), id) != ""
		rarities.append("legendary" if gild else reward_rarity(offer["kind"], id))   # (a gold-foil card glows gold)
	host.last_reveal_plan = Host.RewardReveal.plan(rarities, ui.effects_level())
	if host.last_reveal_plan.is_empty() or not ui.is_inside_tree():
		host.revealed_offer = key
		return
	host.revealed_offer = key
	Host.RewardReveal.hold(faces, host.last_reveal_plan)
	var plan = host.last_reveal_plan
	var reveal = func(): Host.RewardReveal.play(faces, plan, ui)
	if _in_chest(offer):
		Chest.show_over(ui, "Boss treasure" if offer["kind"] == "loot" else "Treasure", reveal)
	else:
		reveal.call()

# Whether this offer comes in a chest to crack open: the first reward of a treasure stop or a boss.
func _in_chest(offer) -> bool:
	if not ui.chest_on() or host.run().state.has("guided") or typeof(host.run().state.get("fight")) == TYPE_DICTIONARY:
		return false
	var n = host.run().current_node()
	var stop = "%s:%s:%s" % [host.run().state.get("seed", 0), host.run().state.get("floor", 0), host.run().state.get("node", "")]
	if n == null or not Chest.due(str(offer["kind"]), str(n.get("type", ""))) or stop == _chest_at:
		return false
	_chest_at = stop
	return true

# How rare an offered reward is: cards, powers, relics and items carry a rarity; support champions and boss treasures
# are legendary, a champion's own card is epic at least.
func reward_rarity(kind, id):
	match kind:
		"item", "upgrade":
			return host.db().items.get(id["item"], {}).get("rarity", "common")
		"champion":
			return "legendary"
		"card":
			var card = host.db().cards.get(id, {})
			var printed = str(card.get("rarity", "common"))
			if card.get("loot", false):
				return "legendary"
			return "epic" if card.get("champion", false) and printed != "legendary" else printed
		"loot":
			return "legendary"
		"ultimate":
			return "epic"
	var src = host.db().ability_source(id)
	return src.get("rarity", "common") if src != null else "common"

# Girlfriend mode's "Pick for me": the rarest choice, ties settled by the run's seed and stop (GirlfriendMode.auto_pick).
func pick_for_me():
	var offer = host.run().state["offer"]
	var rarities = offer["options"].map(func(o): return reward_rarity(offer["kind"], o))
	var i = Host.GirlfriendModeScript.auto_pick(rarities, "%s:%s:%d" % [host.run().state.get("seed", 0), host.run().state.get("node", ""), int(host.run().state.get("rerolls", 0))])
	if i < 0:
		return
	if ui.goals != null:
		ui.goals.record_event({"gf_auto_picks": 1}, ui.local_now())
	ui.message = Host.GirlfriendModeScript.line("pick", int(host.run().state.get("stats", {}).get("wins", 0)))
	host._on_reward(i)

func _on_reroll():
	var ok = host.run().reroll()
	ui.message = "" if ok else "No rerolls left."
	ui.sfx("dice" if ok else "deny")
	ui.save_run()
	ui.show_run()

const UPRIGHT_SUPPORT_MARGIN = 56.0   # the reward panel's glass and the page's sides
const SUPPORT_REST_H = 250.0   # a support column without its picture, and the gaps round it
const SUPPORT_SIDE_W = 144.0     # phones: the painting down the side of a column, and what the rows beside it need
const SUPPORT_SIDE_SLIM = 104.0  # (sideways)
const SUPPORT_ROWS_MIN = 270.0
const SUPPORT_SIDE_MOST = 440.0
const SUPPORT_BANNER_MIN = 110.0   # a shorter picture shows too little of the champion: leave it out

# How tall the paintings over the support columns may be.
func support_banner_h() -> float:
	return clampf(reward_room().y - SUPPORT_REST_H, 0.0, Host.SUPPORT_BANNER_H)

func _support_face(parent, c, side: Vector2, name = "", region = ""):
	var pic = Host.ArtTile.new().setup(name, [region], str(host.db().art_file(c["card"])))
	pic.face = true
	pic.name = "SupportBanner"
	pic.custom_minimum_size = side
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(pic)

func _support_offer(parent, champ_id, copies, on_press, items = [], scale = 1.0, reward = false):
	var c = host.db().champions[champ_id]
	var w = Host.SUPPORT_COL_W   # the page is wide enough for three; only the height gives way (scale)
	# the champion's painting, cut to the face: over its column with the name on it, as tall as the page allows; on
	# phones (2026-12-25: a small round picture told nobody apart) down the side of its column. A page with no height
	# keeps the round one.
	var banner_h = support_banner_h() if reward and not Host.UITheme.phone else 0.0
	var banner = banner_h >= SUPPORT_BANNER_MIN
	var side_w = 0.0
	if banner and ui._content_w() >= 1500.0:   # a wide PC page (UI pass 12): wider columns too
		w = Host.SUPPORT_COL_W_WIDE
	elif reward and Host.UITheme.upright and Host.UITheme.phone_pages:   # one a row: the page's width (UI pass 50)
		w = max(w, ui._content_w() - UPRIGHT_SUPPORT_MARGIN)
		side_w = SUPPORT_SIDE_W
	elif reward and Host.UITheme.phone_pages:   # sideways: the columns share the page
		var n = max(1, host.run().state["offer"]["options"].size()) if host.run() != null else 3
		w = clampf((reward_room().x - 16.0 * (n - 1)) / n - 6.0, w, SUPPORT_SIDE_MOST)
		side_w = SUPPORT_SIDE_SLIM if w - SUPPORT_SIDE_SLIM >= SUPPORT_ROWS_MIN else 0.0
	var panel = PanelContainer.new()
	var st = Host.UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.92), Host.UITheme.GOLD_DIM, Color(0, 0, 0, 0.5), 1, 12, 10)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", st)
	panel.name = "SupportPanel_%d" % host.last_support_panels.size()
	panel.set_meta("support_champion", champ_id)
	panel.custom_minimum_size.x = w
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = "Tap to choose %s, then Select" % c["name"]
	# a tap (press and let go in about the same place) chooses it; a drag that scrolls the page does not
	panel.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				panel.set_meta("press_at", e.global_position)
			elif panel.has_meta("press_at") and e.global_position.distance_to(panel.get_meta("press_at")) < 14.0:
				panel.remove_meta("press_at")
				on_press.call())
	parent.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side_w > 0.0:
		var pair = HBoxContainer.new()
		pair.add_theme_constant_override("separation", 12)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(pair)
		_support_face(pair, c, Vector2(side_w - 12.0, 0))
		pair.add_child(col)
		w -= side_w
	else:
		panel.add_child(col)
	var region = str(c.get("region", ""))
	if banner:
		_support_face(col, c, Vector2(w - 24, banner_h), c["name"], region)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.visible = not banner   # (the painting carries the name)
	col.add_child(head)
	var por = Host.AdventureFeel.RoundPortrait.new().setup_round(str(host.db().art_file(c["card"])), 0, (52.0 if Host.UITheme.phone else round(72 * clamp(scale, 0.7, 1.0))))
	por.name = "SupportPortrait"
	por.set_meta("zoom_card", c["card"])
	por.pressed.connect(on_press)
	por.visible = side_w <= 0.0
	head.add_child(por)
	var names_col = VBoxContainer.new()
	names_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names_col.add_theme_constant_override("separation", 0)
	names_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(names_col)
	var title = ui._add_label(names_col, c["name"].to_upper(), 15)
	Host.UITheme.heading(title, 15, Host.UITheme.GOLD_BRIGHT, 2, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = w - (120 if side_w <= 0.0 else 24)
	if region != "" and not Host.UITheme.phone:
		ui._add_label(names_col, region, 11, Host.UITheme.DIM)
	var beside_face = Host.UITheme.phone and not banner   # where the small lines go
	# Its synergy buckets; the ones it shares with your champion in gold.
	var shared = host.run().support_fit(champ_id) if host.run() != null else []
	var names = []
	for sid in Host.Synergies.of_champion(host.db(), champ_id):
		names.append(Host.Synergies.name_of(host.db(), sid))
	var words_w = w - (110 if beside_face and side_w <= 0.0 else 24)
	var says = host.helper().reason("champion", champ_id)
	if not says.is_empty():
		host.helper().add(names_col if beside_face else col, says, words_w, 1 if Host.UITheme.phone else host.helper().lines_for([says], words_w), 0, true)
	elif not names.is_empty():
		var syn = ui._add_label(names_col if beside_face else col, ("SYNERGY: " if not shared.is_empty() else "") + ", ".join(PackedStringArray(names)), 12,
			Host.UITheme.GOLD if not shared.is_empty() else Host.UITheme.DIM)
		syn.name = "SupportSynergy"
		syn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		syn.custom_minimum_size.x = words_w
		syn.max_lines_visible = 1 if Host.UITheme.phone else 2
		syn.tooltip_text = syn.text
		syn.mouse_filter = Control.MOUSE_FILTER_PASS
		syn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if reward and ui.team_on():
		_team_line(names_col if beside_face else col, c, words_w)
	var list = VBoxContainer.new()
	list.name = "SupportCards"
	list.add_theme_constant_override("separation", 4)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(list)
	var champ_detail = "%s\n%s\n\n%dx champion card joins your deck.\n\n%s" % [c["name"], c.get("description", ""), copies, Host.CardView.card_info(host.db(), c["card"])]
	var face = _support_row(list, "SupportChampionCard", c["card"], c["card"], copies, [], champ_detail, w, reward)
	var shown = []
	for id in c.get("support_cards", []):
		if not host.db().cards.has(id):
			continue
		var with = []
		for pair in items:
			if pair[0] == id and host.db().items.has(pair[1]):
				with.append(pair[1])
		var card_id = id
		for it in with:
			var armed = host.db().with_item(card_id, it)
			if armed != "":
				card_id = armed
		shown.append(card_id)
		var lines = []
		for it in with:
			lines.append("Item: %s - %s" % [host.db().items[it]["name"], host.db().items[it]["text"]])
		var detail = "%s\n%s\n\n%s" % [host.db().cards[id]["name"], Host.CardView.join_lines(lines) if not lines.is_empty() else "No item.", Host.CardView.card_info(host.db(), card_id)]
		_support_row(list, "SupportCard_%d" % (shown.size() - 1), id, card_id, 1, with, detail, w, reward)
	host.last_support_panels.append({"champion": champ_id, "cards": shown})
	return panel

# What this champion and yours can do together (src/engine/team_ult.gd): the move's name, its rules on hover or a tap.
func _team_line(box, champion: Dictionary, w: float):
	var move = Host.TeamUI.pair(host.db(), host.run().champion_entry(), champion, host.run().state.get("ult_ups", []))
	if move.is_empty():
		return
	var l = ui._add_label(box, "TOGETHER: %s" % move["name"], 12, Host.TeamUI.FULL)
	l.name = "SupportTeam"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	l.max_lines_visible = 1
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.tooltip_text = "Team Ultimate with %s: %s\n%s" % [str(champion["name"]).get_slice(",", 0), move["name"], move["text"]]
	l.set_meta("tap_tip", true)
	l.mouse_filter = Control.MOUSE_FILTER_PASS

# One card row of a support column: the mana cost in a gem, the name, how many copies join, the items it arrives
# with as hexagons and a rarity mark. A click opens the card big (with its items). On touch in a reward the tap is
# left to the column, which chooses it (its gui_input sees the tap too), and a hold opens the card big (meta
# zoom_card): the rows fill most of the column, so every tap on it also covered the page with the big card (bug
# sweep 2026-12-11, reward_tap_check).
const ROW_LETTERS_MIN = 12
func _support_row(list, row_name, base_id, card_id, copies, with, detail, w, reward = false):
	var card = host.db().cards.get(base_id, {})
	var b = Button.new()
	b.name = row_name
	b.custom_minimum_size = Vector2(w - 24, Host.SUPPORT_ROW_H - (4 if Host.UITheme.phone else 0))
	b.set_meta("zoom_card", card_id)
	b.set_meta("compact", true)
	b.tooltip_text = detail
	b.pressed.connect(func():
		if not (reward and Host.TouchInput.is_touch()):
			ui.open_card_zoom(ui._card_info(card_id)))
	var st = Host.UITheme.box(Color(0.06, 0.08, 0.2, 0.95), Color(Host.UITheme.GOLD, 0.22), 1, 8)
	var hot = st.duplicate()
	hot.border_color = Host.UITheme.GOLD
	for s in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("hover_pressed", hot)
	list.add_child(b)
	host._hover(b, detail)
	var info = ui._card_info(card_id)
	b.mouse_entered.connect(func(): ui._show_inspect(detail, b, info))   # the card big beside the row, with its items
	b.mouse_exited.connect(ui._hide_inspect)
	var row = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var gem = Label.new()
	gem.text = str(int(card.get("cost", 0)))
	gem.custom_minimum_size = Vector2(30, 30)
	gem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gem.add_theme_stylebox_override("normal", Host.UITheme.box(Color("#2a55c8"), Color("#9fc4ff"), 2, 15))
	gem.add_theme_font_size_override("font_size", Host.UITheme.fs(15))
	gem.add_theme_color_override("font_color", Color.WHITE)
	row.add_child(gem)
	var nm = Label.new()
	nm.text = str(card.get("name", base_id))
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.add_theme_font_size_override("font_size", Host.UITheme.fs(14))
	nm.add_theme_color_override("font_color", Host.UITheme.GOLD_BRIGHT if card.get("champion", false) else Host.UITheme.TEXT)
	row.add_child(nm)
	# a long name takes smaller letters before it is cut (a sideways phone's rows stand beside the painting)
	var room = w - 24 - 14 - 30 - 8 - 26 - 34 * with.size() - (32 if copies > 1 else 0)
	var letters = Host.UITheme.fs(14)
	var font = nm.get_theme_font("font")
	while letters > ROW_LETTERS_MIN and font.get_string_size(nm.text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x > room:
		letters -= 1
	nm.add_theme_font_size_override("font_size", letters)
	for it in with:
		var ic = host.item_icon(row, it, 26)
		if ic != null:
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if copies > 1:
		var x = Label.new()
		x.text = "x%d" % copies
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		x.add_theme_font_size_override("font_size", Host.UITheme.fs(14))
		x.add_theme_color_override("font_color", Host.UITheme.GOLD)
		row.add_child(x)
	var rarity = "champion" if card.get("champion", false) else str(card.get("rarity", "common"))
	var mark = Label.new()
	mark.text = "\u2b22"
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.add_theme_font_override("font", Host.UITheme.symbols())
	mark.add_theme_font_size_override("font_size", Host.UITheme.fs(16))
	mark.add_theme_color_override("font_color", Host.UITheme.GOLD if rarity == "champion" else Host.RARITY_COLORS.get(rarity, Host.UITheme.DIM))
	mark.tooltip_text = rarity.capitalize()
	row.add_child(mark)
	return b

# ---------- draft ----------
func show_draft():
	var d = host.run().state["draft"]
	var parts = host._layout("Draft", true)   # the run panel in its drawer: the cards take the room (UI pass 18)
	var main = parts[0]
	var head = ui._add_label(main, "Pick a card for your deck.  %d pick%s left." % [int(d["left"]), "" if int(d["left"]) == 1 else "s"], 18, ui.PROMPT_COLOR)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap = Control.new()
	gap.custom_minimum_size.y = 30
	main.add_child(gap)
	var upright = Host.UITheme.upright and Host.UITheme.phone_pages
	var sep = 12 if upright else 34
	var room = reward_room()
	var side_phone = Host.UITheme.phone_pages and not upright
	if side_phone:
		gap.custom_minimum_size.y = 12
		room.y += DRAFT_REST   # reward_room already leaves out the title, prompt and footer, and the reroll sits in the footer
	elif not upright:
		room.y += DRAFT_PC_SLACK
	var says = d["options"].map(func(id): return host.helper().reason("card", id))
	var helped = says.any(func(r): return not r.is_empty())
	if helped and not side_phone:   # the line under each card is taller than the note it takes the place of
		room.y -= (host.helper().height(2) - DRAFT_NOTE) * (2 if upright and d["options"].size() >= 3 else 1)
	var fit = draft_fit(d["options"].size(), room, Vector2(164, 230) if Host.UITheme.phone else Vector2(204, 286), sep, upright)
	var card_size = fit[0]
	var row
	if fit[1]:
		row = HFlowContainer.new()   # two a row, the odd card centred under them
		row.alignment = FlowContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("h_separation", sep)
		row.add_theme_constant_override("v_separation", 8)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	else:
		row = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", sep)
	main.add_child(row)
	var hint = host.run().draft_suggest()
	for i in range(d["options"].size()):
		var id = d["options"][i]
		var detail = host.helper().with_words(says[i], Host.CardView.card_info(host.db(), id))
		var holder = VBoxContainer.new()
		holder.add_theme_constant_override("separation", 6)
		row.add_child(holder)
		var b = ui._card_widget(holder, ui._card_info(id), "offer", card_size, false, _on_draft.bind(i), detail)
		host._hover(b, detail)
		if helped:
			if i == hint:
				host._foot_tag(b, "SuggestedTag", "SUGGESTED", Host.UITheme.GOLD_BRIGHT, Host.UITheme.GOLD_DIM, 1.0)
			host.helper().add(holder, says[i], card_size.x, 2)
			continue
		var note = ui._add_label(holder, "SUGGESTED" if i == hint else " ", 11)
		Host.UITheme.heading(note, 11, Host.UITheme.GOLD_DIM, 2, 700)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fit[1]:
		_two_wide(row, sep, true)
	var foot = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	if side_phone:
		foot = host.page_footer()   # beside the champion chip: the cards keep the button's height
	else:
		main.add_child(foot)
	var rr = ui._add_button(foot, "Reroll the offer (%d left)" % int(host.run().state.get("rerolls", 0)), _on_draft_reroll)
	rr.disabled = int(host.run().state.get("rerolls", 0)) <= 0
	if side_phone:
		rr.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
	if not Host.UITheme.phone_pages and ui.is_inside_tree() and ui.size.y - DRAFT_TOP - card_size.y - DRAFT_REST >= DRAFT_CURVE_ROOM:
		_draft_curve(main)
	ui.render_count += 1

# PC (UI pass 43): under the draft's cards, the deck so far as a mana curve, so a pick can fill a gap (the lower
# half of the page was empty).
const DRAFT_CURVE_ROOM = 250.0
const DRAFT_TOP = 190.0   # the title bar, the prompt and the gap over the cards
const DRAFT_CURVE_W = 760.0

func _draft_curve(main):
	var deck = host.run().state.get("deck", [])
	var cards = []
	for cid in deck:
		var base = CardDB.base_of(str(cid))
		if host.db().cards.has(base):
			cards.append([int(host.db().cards[base].get("cost", 0)), Host.CardView.kind_of(host.db().cards[base]) in ["unit", "champion"]])
	ui._spacer(main, 18)
	var mid = CenterContainer.new()
	main.add_child(mid)
	var panel = PanelContainer.new()
	panel.name = "DraftDeckCurve"
	panel.custom_minimum_size.x = DRAFT_CURVE_W
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass(false, 10))
	mid.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var head = ui._add_label(col, "YOUR DECK SO FAR  -  %s" % Host.UITheme.counted(cards.size(), "cards").to_upper(), 13)
	Host.UITheme.heading(head, 13, Host.UITheme.GOLD, 2, 700)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var curve = ManaCurve.new()
	curve.name = "ManaCurve"
	col.add_child(curve)
	curve.setup(cards)
	curve.custom_minimum_size.y = 160

# The draft's card size and layout for n choices in `room` (UI pass 16: the cards were a fixed 164 px on every
# screen, a strip at the top of an upright phone with two thirds of the page empty): one row, or upright two a row,
# whichever draws the cards bigger; never smaller than `base` (the page scrolls then, as before) and at most 1.6x it.
# Returns [size, two_a_row].
static func draft_fit(n: int, room: Vector2, base: Vector2, sep: float, upright: bool) -> Array:
	var ratio = base.y / base.x
	var h = room.y - DRAFT_REST   # the "SUGGESTED" line, the gap above the cards and the reroll button
	var one = min((room.x - 20.0 - (n - 1) * sep) / float(max(n, 1)), (h - 20.0) / ratio)
	var two = 0.0
	if upright and n >= 3:
		var rows = ceil(n / 2.0)
		two = min((room.x - 20.0 - sep) / 2.0, (h - rows * 28.0) / rows / ratio)
	var w = max(one, two)
	w = clamp(w, base.x, base.x * 1.6)
	return [Vector2(floor(w), floor(w * ratio)), two > one and w > base.x]

const DRAFT_REST = 120.0
const DRAFT_NOTE = 16.0   # the "SUGGESTED" note under a card without the reward helper
# PC (UX round 5): reward_room counts a reward page's run-panel hint and second title row, which the draft page has
# not, so at 1280x800 its cards stopped a fifth of the page above the champion chip with nothing below them.
const DRAFT_PC_SLACK = 100.0

func _on_draft_reroll():
	if host.run().draft_reroll():
		ui.sfx("dice")
		ui.save_run()
	ui.show_run()

func _on_draft(i):
	ui.sfx("draw")
	host.run().draft_pick(i)
	ui.save_run()
	ui.show_run()
