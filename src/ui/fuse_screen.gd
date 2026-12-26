extends RefCounted
# The camp's Fuse page (Thomas, 2026-12-22; rules in src/adventure/camp_fusion.gd): the run's deck on one side, the
# forge on the other. Tap two cards and the forge shows the card they become, with how many copies it makes; a card that
# does not go with the first one is dimmed and says why. `host` is the AdventureScreens, `ui` the running main.gd.
# Nothing changes until FUSE is pressed; "Back to camp" leaves the camp's time unspent.
const DayNight = preload("res://src/adventure/day_night.gd")
const Host = preload("res://src/ui/adventure_screens.gd")
const CampFusion = preload("res://src/adventure/camp_fusion.gd")
const Fusion = preload("res://src/engine/fusion.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")
const PairSynergy = preload("res://src/content/pair_synergy.gd")
const FusedLook = preload("res://src/ui/fused_look.gd")

const CardGrid = preload("res://src/ui/card_grid.gd")
const Medal = preload("res://src/ui/stop_medal.gd")

const RESULT_ASPECT = 1.4      # card height for its width
const PAGE_REST = 214.0        # the run bar, the footer, the panel's edges and the lines under the forge
const PHONE_REST = 46.0        # phones: their taller buttons and letters
const RESULT_H = [250.0, 470.0]
const SHOW_TIME = 1.25         # seconds the finished card stays before the road goes on

var ui
var host:
	get: return ui.adventure_ui
var picks = []        # base ids, in the order they were tapped (at most two)
var tiles = {}        # base id -> its card in the deck list
var entries = []      # CampFusion.choices
var forge             # the box the forge is rebuilt in
var fuse_button
var note = ""         # what the last tap said ("" = the plain words)

func _init(screens):
	ui = screens.ui

func show():
	picks = []
	note = ""
	tiles = {}
	entries = CampFusion.choices(host.run())
	var main = host._layout("Fuse", true)[0]
	Host.SceneBackdrop.add(ui.screen_root, host.scene_file(host.scene_id(host.run().current_node()), "healer"), ui.edge_margins, ui.effects_level() if ui.is_inside_tree() else "off", DayNight.now(host.run()))
	var upright = Host.UITheme.upright and Host.UITheme.phone_pages
	var row = HBoxContainer.new() if not upright else VBoxContainer.new()
	row.name = "FuseRow"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14 if not upright else 10)
	main.add_child(row)
	var deck = _glass("FuseDeck")
	deck.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var anvil = _glass("FuseForge")
	for part in ([anvil, deck] if upright else [deck, anvil]):
		row.add_child(part)
	_deck_list(deck)
	forge = VBoxContainer.new()
	forge.add_theme_constant_override("separation", 8)
	forge.alignment = BoxContainer.ALIGNMENT_CENTER
	anvil.add_child(forge)
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	host.page_footer().add_child(foot)
	var back = ui._add_button(foot, "Back to camp", _on_back)
	back.name = "FuseBack"
	back.set_meta("back", true)
	back.custom_minimum_size.x = 170
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	fuse_button = Host.UITheme.primary(ui._add_button(foot, "Fuse", _on_fuse))
	fuse_button.name = "FuseGo"
	fuse_button.custom_minimum_size.x = 200
	refresh()
	ui.render_count += 1

func _glass(id) -> PanelContainer:
	var p = PanelContainer.new()
	p.name = id
	var look = Host.UITheme.glass()
	look.bg_color = Color(0.02, 0.03, 0.08, 0.84)
	p.add_theme_stylebox_override("panel", look)
	return p

func _deck_list(panel):
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(Host.UITheme.SectionTitle.new("Your deck", "%d cards" % host.run().state["deck"].size()))
	var scroll = ScrollContainer.new()
	scroll.name = "FuseScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var pad = MarginContainer.new()   # room for the ring round a picked card
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	scroll.add_child(pad)
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	pad.add_child(list)
	for part in parts():
		if part["name"] != "":
			var head = Host.UITheme.SectionTitle.new(part["name"])
			head.name = "FusePart%d" % list.get_child_count()
			list.add_child(head)
		_cards(list, part["entries"])

# The deck's cards as the page shows them: [{"name", "entries"}]. Two champions on the road (src/adventure/pair_run.gd)
# each have their own part, so a card of one is easily joined with a card of the other.
func parts() -> Array:
	var state = host.run().state
	if not PairRun.on(state):
		return [{"name": "", "entries": entries}]
	var owners = PairRun.owners(host.db(), state)
	var out = []
	for cid in PairRun.champions(state) + [""]:
		var name = PairSynergy.short_name(host.db(), cid) + "'s cards" if cid != "" else "Found on the road"
		var mine = entries.filter(func(e): return str(owners.get(e["base"], "")) == cid)
		if not mine.is_empty():
			out.append({"name": name, "entries": mine})
	return out

func _cards(list, some: Array):
	var flow = CardGrid.new().setup(Vector2(120, 168))
	list.add_child(flow)
	for e in some:
		var info = ui._card_info(e["id"])
		if e["count"] > 1:
			info["status"] = ["x%d in deck" % e["count"]]
		var b = ui._card_widget(flow, info, "none", Vector2(120, 168), true, _on_card.bind(e["base"]), Host.CardView.card_info(host.db(), e["id"]))
		b.name = "FuseCard_" + str(e["base"]).replace(":", "_")
		tiles[e["base"]] = b

# How tall the finished card may be on this page.
func _result_h() -> float:
	var m = ui.edge_margins
	var page_h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 600 else 800.0
	if Host.UITheme.upright and Host.UITheme.phone_pages:
		return 336.0
	return clampf(page_h - m[1] - m[3] - PAGE_REST - (PHONE_REST if Host.UITheme.phone_pages else 0.0), RESULT_H[0], RESULT_H[1])

func plan() -> Dictionary:
	return CampFusion.plan(host.run(), picks[0], picks[1]) if picks.size() == 2 else {}

# Rebuilds the forge and re-marks the deck list for the cards picked now.
func refresh():
	for c in forge.get_children():
		forge.remove_child(c)
		c.queue_free()
	var p = plan()
	var h = _result_h()
	var gap = 10.0
	var small = Vector2(0, floor((h - 34.0) / 2.0))
	small.x = floor(small.y / RESULT_ASPECT)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(gap))
	forge.add_child(row)
	var pair = VBoxContainer.new()
	pair.add_theme_constant_override("separation", 0)
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(pair)
	_slot(pair, 0, small)
	pair.add_child(_sign("+"))
	_slot(pair, 1, small)
	row.add_child(_sign("="))
	var big = Vector2(floor(h / RESULT_ASPECT), h)
	if p.has("id"):
		var w = ui._card_widget(row, ui._card_info(p["id"]), "none", big, false, _on_result, Host.CardView.card_info(host.db(), p["id"]))
		w.name = "FuseResult"
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		var empty = EmptySlot.new()
		empty.name = "FuseEmpty"
		empty.words = "One card with both effects, both stats and all their items"
		empty.sign = "power"
		empty.custom_minimum_size = big
		empty.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(empty)
	var under = HBoxContainer.new()
	under.add_theme_constant_override("separation", 10)
	forge.add_child(under)
	var line = ui._add_label(under, _words(p), 14, ui.PROMPT_COLOR if p.has("why") or note != "" else Host.UITheme.TEXT)
	line.name = "FuseNote"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.custom_minimum_size = Vector2(200, 44)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if can_swap():
		var swap = ui._add_button(under, "Swap", _on_swap)
		swap.name = "FuseSwap"
		swap.tooltip_text = "The first card gives the fused card its place in your deck, its level-ups and the front of its name"
		swap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fuse_button.disabled = not p.has("id")
	for base in tiles:
		var b = tiles[base]
		var why = why_dim(base)
		b.mark = "selected" if picks.has(base) else ("playable" if why == "" and picks.size() == 1 else "none")   # (what goes with the first card; all of them glowed before)
		b.dim = why != "" and not picks.has(base)
		b.queue_redraw()

# Two different cards of the same kind can trade places (the first one leads); any other pair has a fixed order.
func can_swap() -> bool:
	if picks.size() < 2 or picks[0] == picks[1] or plan().has("why"):
		return false
	var cards = host.db().cards
	return Fusion.rank(cards[picks[0]]) == Fusion.rank(cards[picks[1]])

# Why a card of the list does not go with the first pick ("" when it does or nothing is picked yet).
func why_dim(base) -> String:
	return CampFusion.why_not(host.run(), picks[0], base) if not picks.is_empty() else ""

func _words(p) -> String:
	if note != "":
		return note
	if p.has("why"):
		return p["why"]
	if picks.is_empty():
		return "Tap two cards of your deck to fuse them." if not PairRun.on(host.run().state) else "Tap two cards to fuse them. A card from each champion works too."
	if picks.size() == 1:
		return "Now tap the card to fuse into %s%s." % [host.db().cards[picks[0]]["name"], ", or tap it again for two of its copies" if why_dim(picks[0]) == "" else ""]
	return result_words(host.db(), host.run(), p)

# What a fusion does to the deck, in one or two sentences.
static func result_words(db, run, p) -> String:
	var name = db.cards[p["id"]]["name"]
	var out = "You get %s." % (name if p["made"] == 1 else "%d copies of %s" % [p["made"], name])
	var over = []
	for base in [p["lead"], p["part"]]:
		var had = run.state["deck"].filter(func(id): return db.base_of(id) == base and not Fusion.is_fused(id)).size()
		var used = p["made"] * 2 if p["lead"] == p["part"] else (p["made"] if base == p["lead"] else p["spent"])
		if had > used and over.size() < 1:
			over.append("%d plain %s %s." % [had - used, db.cards[base]["name"], "stays" if had - used == 1 else "stay"])
	over.append("Deck: %d to %d cards." % [run.state["deck"].size(), p["left"]])
	return out + " " + " ".join(PackedStringArray(over))

func _slot(parent, i, card_size):
	if i < picks.size():
		var id = picks[i]
		for e in entries:
			if e["base"] == picks[i]:
				id = e["id"]
		var w = ui._card_widget(parent, ui._card_info(id), "selected", card_size, true, _on_slot.bind(i), Host.CardView.card_info(host.db(), id))
		w.name = "FuseSlot%d" % i
		return
	var empty = EmptySlot.new()
	empty.name = "FuseSlot%d" % i
	empty.words = "First card" if i == 0 else "Second card"
	empty.custom_minimum_size = card_size
	parent.add_child(empty)

func _sign(t) -> Label:
	var l = Label.new()
	l.text = t
	Host.UITheme.heading(l, 24, Host.UITheme.GOLD, 0, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(20, 34)
	return l

# A place for a card that is not there yet: the back of a card in dark glass, its sign over its words.
class EmptySlot extends Control:
	var words = ""
	var sign = "card"
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l = Label.new()
		l.text = words
		Host.UITheme.heading(l, 15 if sign != "card" else 13, Host.UITheme.DIM, 1, 600)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		l.anchor_top = 0.62
		l.offset_top = 0
		add_child(l)
	func _draw():
		var ci = get_canvas_item()
		var gold = Host.UITheme.GOLD
		var cut = maxf(8.0, size.x * 0.07)
		Host.UITheme.plate(Color("#18204a"), Color("#080b1e"), Color(gold, 0.30), Color(gold, 0.85), int(cut)).draw(ci, Rect2(Vector2.ZERO, size))
		var inset = size.x * 0.055
		Host.UITheme.plate(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(gold, 0.14), Color(gold, 0.4), int(cut * 0.8)).draw(ci, Rect2(Vector2(inset, inset), size - Vector2(inset, inset) * 2.0))
		var r = size.x * 0.20
		var c = Vector2(size.x / 2.0, size.y * 0.40)
		Medal.draw(self, c, r, r * 0.13, Color("#8a7443"), Color("#111a44"))
		Medal.sign(self, sign, c, r * 0.48, Color(gold, 0.9))

# ---------- taps ----------
func _on_card(base):
	note = ""
	if picks.is_empty():
		picks = [base]
	elif picks.size() == 1 and picks[0] == base and why_dim(base) != "":
		picks = []   # a single copy tapped again: put back
	else:
		var why = why_dim(base)
		if why != "":
			note = why
			ui.sfx("deny")
			refresh()
			return
		picks = [picks[0], base]
	ui.sfx("click")
	refresh()

func _on_slot(i):
	note = ""
	picks.remove_at(i)
	ui.sfx("click")
	refresh()

func _on_swap():
	picks.reverse()
	ui.sfx("click")
	refresh()

func _on_result():
	var p = plan()
	if p.has("id"):
		ui.open_card_zoom(ui._card_info(p["id"]))

func _on_back():
	ui.sfx("click")
	ui.show_run()

func _on_fuse():
	var p = plan()
	if not p.has("id"):
		return
	var spots = [_rect("FuseSlot0"), _rect("FuseSlot1"), _rect("FuseResult")]
	var id = CampFusion.fuse(host.run(), picks[0], picks[1])
	if id == "":
		return
	ui.save_run()
	ui.sfx("equip")
	var said = "%s joined your deck." % (host.db().cards[id]["name"] if p["made"] == 1 else "%d copies of %s" % [p["made"], host.db().cards[id]["name"]])
	if not _smelt(id, spots, said):
		_go_on(said)

func _go_on(said):
	ui.show_run()
	if ui.toasts != null:
		ui.toasts.say(said)

func _rect(id) -> Rect2:
	var c = forge.find_child(id, true, false)
	return c.get_global_rect() if c is Control and c.is_inside_tree() else Rect2()

# The moment itself, over the page (the fusion is saved already): the two cards slide together, flash, and the fused
# card stands there until SHOW_TIME is over or a tap. False when effects are off or outside the scene tree.
func _smelt(id, spots, said) -> bool:
	if not Host.MenuFx.on(ui) or Host.UITheme.reduced_motion or spots.any(func(r): return r.size == Vector2.ZERO):
		return false
	var veil = Smelt.new()
	veil.name = "FuseMoment"
	veil.setup(ui, [ui._card_info(_shown(0)), ui._card_info(_shown(1))], ui._card_info(id), spots)
	Host.MenuFx.layer(ui).add_child(veil)
	veil.done.connect(_go_on.bind(said))
	veil.play()
	return true

func _shown(i) -> String:
	for e in entries:
		if e["base"] == picks[i]:
			return e["id"]
	return picks[i]

class Smelt extends Control:
	signal done
	var ui
	var pair = []
	var made
	var to = Vector2.ZERO
	var over = false

	func setup(main_ui, two, fused, spots):
		ui = main_ui
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var dark = ColorRect.new()
		dark.color = Color(0.01, 0.01, 0.04, 0.82)
		dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dark)
		to = spots[2].get_center()
		for i in range(2):
			pair.append(_card(two[i], spots[i]))
		made = _card(fused, spots[2])
		made.visible = false

	func _card(info, r: Rect2) -> Control:
		var w = ui.CardWidget.new()
		w.custom_minimum_size = r.size
		w.size = r.size
		w.setup(info, "none", false)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(w)
		w.position = r.position
		w.pivot_offset = r.size / 2
		return w

	func play():
		var t = create_tween()
		t.set_parallel(true)
		for i in range(2):
			var w = pair[i]
			t.tween_property(w, "position", to - w.size / 2 + Vector2(-0.3 if i == 0 else 0.3, 0) * w.size.x, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.tween_property(w, "rotation", 0.12 if i == 0 else -0.12, 0.42)
			t.tween_property(w, "modulate", Color(2.2, 1.7, 1.0), 0.18).set_delay(0.26)
		t.chain().tween_callback(_flash)
		t.chain().tween_interval(SHOW_TIME)
		t.chain().tween_callback(finish)

	func _flash():
		for w in pair:
			w.visible = false
		made.visible = true
		ui.sfx("level_up")
		var l = Host.MenuFx.layer(ui)
		var at = to + get_global_rect().position
		Host.MenuFx._paint(l, "forge", at, 0.0, {"seed": 5, "scale": 1.5})
		Host.MenuFx._ring(l, at, FusedLook.GLOW, 0.0, 2.2)
		Host.MenuFx.pop(made, 1.1, Color(2.0, 1.6, 1.1))

	func _gui_input(event):
		if event is InputEventMouseButton and event.pressed and made.visible:
			finish()

	func finish():
		if over:
			return
		over = true
		done.emit()
		queue_free()
