extends RefCounted
# The battle screen's layout: the redraw (_refresh), its columns and bars, the chips on the battle bar, side plates,
# Nexus orbs, the table, the right column with the prompt and piles, overlays (choices, boss intro, speech, danger
# edges), the sandbox tools drawer and the hover card panel. Split out of src/ui/main.gd (refactor, 2026-12-11); main
# loads it on first use and forwards its calls here. `ui` is the running main.gd (its vars and battle state stay
# there); main's constants and preloads are read as Main.<NAME>. The board, lanes and hand are src/ui/battle_board.gd.
const Main = preload("res://src/ui/main.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const BattlefieldView = preload("res://src/ui/battlefield_view.gd")

var ui

func _init(host):
	ui = host
	lethal = LethalUI.new(host)

func _effect_chip(bar) -> Variant:
	var src = ui.db.ability_source(ui.battle_effect) if ui.battle_effect != "" else null
	if src == null:
		return null
	var chip = Button.new()
	chip.text = "ENEMY EFFECT: " + str(src["name"]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(0.82, 0.6, 1.0))
	var text = "%s\n%s" % [src["name"], str(src["text"])]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	chip.name = "EffectChip"
	chip.set_meta("ref_source", ui.battle_effect)   # the cards and keywords it names beside it (ref_peek.gd)
	bar.add_child(chip)
	return chip

# The left column (UI overhaul part 4): the enemy's hero over the centre line and yours under it, each with its name
# plate and its Nexus gem, then your deck and your champions' level-up progress by your hand.
func _build_left(box):
	box.add_theme_constant_override("separation", 0)
	var phone = Main.UITheme.phone_battle
	var room = ui.CENTRE_Y - 6 - _side_lift()
	if phone and not ui.game.players[ui.FOE].get("ult", {}).is_empty():   # its dial stands over the Nexus number, never on it (folded lanes leave less)
		room = max(room, HERO_FOE_LEAST)
	var foe_h = min(room, HERO_MAX_H)
	_spacer(box, room - foe_h)
	var theirs = _hero(box, ui.FOE, foe_h)
	_spacer(box, 10)
	var mine = _hero(box, ui.ME, HERO_PHONE_H if phone else foe_h)
	if phone:
		mine.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else:
		var gap = Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
	var foot = 4 if phone else 6
	_spacer(box, foot)
	_deck_pile(box, ui.ME)   # your deck by your back row (the enemy's is top right, by theirs)
	_spacer(box, foot)
	box.add_child(Main.ChampionTracker.new().setup(ui.game, ui.ME, Main.LEFT_W))   # your champions' level-up progress
	if not phone and ui.is_inside_tree() and ui.size.y > 0:   # on a low window your hero gives way, never the page
		var rest = -mine.custom_minimum_size.y
		for c in box.get_children():
			rest += c.get_combined_minimum_size().y
		var room_mine = ui.size.y - ui.edge_margins[1] - ui.edge_margins[3] - BAR_H - rest
		mine.custom_minimum_size.y = clampf(room_mine, HERO_PHONE_H, foe_h)
	elif phone and ui.is_inside_tree() and ui.size.y > 0:   # on a phone the enemy's (more lines beside your deck ran the page 15 px over)
		var over = ui.edge_margins[1] + ui.edge_margins[3] + PHONE_BAR_H - ui.size.y
		for c in box.get_children():
			over += c.get_combined_minimum_size().y
		var least = HERO_PHONE_H if ui.game.players[ui.FOE].get("ult", {}).is_empty() else HERO_FOE_LEAST
		if over > 0.0:
			theirs.custom_minimum_size.y = maxf(minf(least, foe_h), foe_h - over)

const PHONE_BAR_H = 44.0       # the same on a sideways phone
const PILE_H = 66.0            # a card of a deck's stack
const ULT_LEAST = 64.0         # the least your Ultimate's button shrinks to there
const HERO_MAX_H = 300.0
const GUARD_Y = 33.0           # the guard bar, just under the name plate
const BAR_H = 48.0             # the top bar and the gap under it
const HERO_FOE_LEAST = 174.0   # the least the enemy's takes there with an Ultimate's dial on it
const HERO_PHONE_H = 116.0    # the least your hero's painting takes on a sideways phone
const PhoneTable = preload("res://src/ui/phone_table.gd")   # who gets a phone battle's height
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const UltimateUI = preload("res://src/ui/ultimate_ui.gd")
const TeamUI = preload("res://src/ui/team_ui.gd")
const GuardUI = preload("res://src/ui/guard_ui.gd")
const MissionUI = preload("res://src/ui/mission_ui.gd")
const PlanUI = preload("res://src/ui/plan_ui.gd")
const Lairs = preload("res://src/adventure/lairs.gd")
const SchemeUI = preload("res://src/ui/scheme_ui.gd")
const TideUI = preload("res://src/ui/tide_ui.gd")
const SmallLandsUI = preload("res://src/ui/small_lands_ui.gd")
const LastStandUI = preload("res://src/ui/last_stand_ui.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const BattleTalk = preload("res://src/ui/battle_talk.gd")
const GiantUI = preload("res://src/ui/giant_ui.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const GoalUI = preload("res://src/ui/goal_ui.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")
const Monster = preload("res://src/engine/monster.gd")
const LethalUI = preload("res://src/ui/lethal_ui.gd")
const RiskUI = preload("res://src/ui/risk_ui.gd")
var lethal   # its warnings (LethalUI)

# A side's hero (hero_panel.gd): painting, name plate, Nexus gem.
func _hero(box, side, height, wide = Main.LEFT_W) -> Control:
	var tint = Color("#5aa2ff") if side == ui.ME else Color("#ff6a5a")
	if side == ui.FOE and int(ui.game.flee_round) > 0:
		tint = Color("#ffd264")   # a golden foe (src/adventure/gilded.gd)
	var h = HeroPanel.new().setup(hero_art(side), tint, plate_acting(side), side == ui.FOE)
	h.name = "Hero%d" % side
	var pl = ui.game.players[side]
	var second = _mate_card(side)
	h.wear = Main.BattleFx.Portraits.wear_of(pl["nexus"], pl.get("max_nexus", pl["nexus"]))
	var over = ui.game.phase == "over" and ui.game.winner >= 0
	if second != "":
		h.pair_with(ui.db.art_file(second))
	Main.BattleFx.Portraits.rest(h, over, ui.game.winner == side)
	_hero_face(h, side, over, hero_face(side))
	if second != "":
		_hero_face(h.mate, side, over, second)
	h.custom_minimum_size = Vector2(wide, height)
	box.add_child(h)
	_side_plate(h, side)
	var plate = h.get_child(h.get_child_count() - 1)
	h.dress(_nexus_orb(side), plate)
	if ui.game.phase == "mulligan":
		h.self_modulate = Main.MULLIGAN_DIM
	if side == ui.FOE and not Main.UITheme.upright:
		var m = _ult_meter(side, 50.0)   # a boss's Ultimate, charging on its painting's shoulder
		if m != null:
			h.add_child(m)
			m.position = Vector2(wide - 54, 34 + (14 if ui.game.players[side].has("guard") else 20 if not _echo().is_empty() else 0))   # clear of the guard bar, or the Echo's band
	_guard(h, side, wide)
	if side == ui.FOE:
		_grudge_title(h, wide)
	var passed = plate.find_child("Passed%d" % side, true, false)
	if passed != null and height >= HeroPanel.LOW:   # a tall panel has room for it on the painting, and the whole name on the plate
		passed.get_parent().remove_child(passed)
		h.add_child(passed)
		var titled = side == ui.FOE and (not _grudge().is_empty() or not _echo().is_empty())
		passed.position = Vector2(6, GUARD_Y + 1.0 + (GuardUI.BAR_H + 3.0 if pl.has("guard") else 0.0) + (21.0 if titled else 0.0))
	SmallLandsUI.badges(ui, h, side)
	ui.hero_widgets[side] = h
	return h

# The painted faces a hero can make (src/ui/drama/faces.gd), and the one it wears now. A painting of its own (a giant, a
# bounty's monster) has none.
func _hero_face(h, side, over, card):
	var Faces = Main.BattleFx.Portraits.Faces
	var wear = range(2).map(func(s): return Main.BattleFx.Portraits.wear_of(ui.game.players[s]["nexus"], ui.game.players[s].get("max_nexus", ui.game.players[s]["nexus"])))
	h.wear_faces(Faces.files(card) if h.art_file == ui.db.art_file(card) else {}, Faces.calm(wear[side], wear[1 - side]) if not over else "happy" if ui.game.winner == side else "hurt")
	if over:
		h.set_process(false)
	else:
		h.tree_entered.connect(func(): Faces.carry_on(h, side), CONNECT_ONE_SHOT)

# The second champion of a pair's battle (src/adventure/pair_run.gd), as it has levelled; "" in every other one.
func _mate_card(side) -> String:
	hero_face(side)   # (works out who leads this battle)
	var card = str(_leads.get("mate", "")) if side == 0 else ""
	return HeroPanel.face(ui.game, side, card) if card != "" else ""

# The grudge of the foe in this battle (src/adventure/grudges.gd), {} at every other stop.
func _grudge() -> Dictionary:
	return _of_foe("grudge")

# The Echo in this battle, your own old deck (src/adventure/echoes.gd), {} at every other stop.
func _echo() -> Dictionary:
	return _of_foe("echo")

func _of_foe(key: String) -> Dictionary:
	var node = ui.run.current_node() if ui.run != null and ui.run.state.get("status", "") == "combat" and ui.battle_name == str(ui.run.current_node().get("name", "")) else null
	var held = node.get(key) if node != null else null
	return held if typeof(held) == TYPE_DICTIONARY else {}

# A grudge foe's earned title ("Bane of Veyra") in red under its name plate, or under the guard bar of a boss (short of
# its Ultimate's dial there). An Echo says which road its deck won, in its own colour.
func _grudge_title(h, wide):
	var held = _grudge()
	var echo = _echo()
	if held.is_empty() and echo.is_empty():
		return
	var band = Label.new()
	band.name = "GrudgeTitle" if echo.is_empty() else "EchoTitle"
	band.text = Grudges.title(ui.db, held).trim_prefix(str(held.get("name", ""))).trim_prefix(", ").to_upper() if echo.is_empty() else Echoes.title(echo)
	band.add_theme_font_override("font", Main.UITheme.ui_font(700, 1))
	band.add_theme_font_size_override("font_size", Main.UITheme.fs(11))
	band.add_theme_color_override("font_color", Grudges.COLOR if echo.is_empty() else Echoes.COLOR)
	band.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	band.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var back = StyleBoxFlat.new()
	back.bg_color = Color("#2a0a08" if echo.is_empty() else "#06222a", 0.88)
	back.set_corner_radius_all(4)
	back.content_margin_left = 4
	back.content_margin_right = 4
	band.add_theme_stylebox_override("normal", back)
	h.add_child(band)
	var guarded = ui.game.players[ui.FOE].has("guard")
	band.position = Vector2(4, GUARD_Y + (GuardUI.BAR_H + 3.0 if guarded else 0.0))
	band.size = Vector2(wide - (62.0 if guarded and not Main.UITheme.upright else 8.0), 18)
	band.tooltip_text = Grudges.brief(ui.db, held) if echo.is_empty() else Echoes.brief(ui.db, echo)
	band.mouse_filter = Control.MOUSE_FILTER_PASS
	band.mouse_entered.connect(ui._on_inspect.bind(band.tooltip_text))
	band.set_meta("tap_tip", true)

# A boss's guard (src/engine/boss_guard.gd): its pips under the name plate, cracks over the painting while it is broken.
func _guard(h, side, wide):
	var g = ui.game.players[side].get("guard", {})
	if g.is_empty():
		return
	if int(g["left"]) <= 0:
		var cr = GuardUI.Cracks.new()
		h.add_child(cr)
		cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cr.offset_top = HeroPanel.PLATE_H
		h.move_child(cr, 0)
	var bar = GuardUI.Bar.new().setup(g, wide - 8.0)
	h.add_child(bar)
	bar.position = Vector2(4, GUARD_Y)
	var text = GuardUI.words(ui.game, side)
	bar.tooltip_text = text
	bar.mouse_entered.connect(ui._on_inspect.bind(text))
	bar.set_meta("tap_tip", true)
	bar.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			ui._on_inspect(text))
	ui.guard_widgets[side] = bar

# The painting that stands for a side: a giant boss's own (src/ui/giant_ui.gd), else its leading card's.
func hero_art(side) -> String:
	var g = ui.game.players[side].get("giant", {})
	var own = GiantUI.art(g["id"]) if not g.is_empty() else ""
	if own == "" and side == ui.FOE and not BountyUI.in_battle(ui).is_empty():
		own = BountyUI.art(BountyUI.in_battle(ui)["id"])
	return own if own != "" else ui.db.art_file(hero_face(side))

# The card whose painting stands for a side (HeroPanel.face); who leads each side is worked out once a battle.
var _leads = {}
func hero_face(side) -> String:
	if _leads.get("battle", -1) != ui.battle_serial:
		var cfg = ui.run.encounter_config() if ui.run != null and ui.run.state.get("status", "") == "combat" else ui.battle_config
		_leads = {"battle": ui.battle_serial}
		var two = cfg.get("player", {}).get("open_champion", [])
		if two.size() == 2:
			_leads["mate"] = str(two[1])
		for s in range(2):
			var c = cfg.get(["player", "enemy"][s], {})
			var own = str(ui.run.state.get("champion", "")) if s == 0 and ui.run != null else ""
			_leads[s] = ui.db.base_of(own) if ui.db.cards.has(own) else HeroPanel.lead_of(ui.db, c["cards"] if c.has("cards") else (ui.db.deck_list(c["deck"]) if c.has("deck") else []))
	if side == 0 and ui.run != null and ui.run.state.has("lair"):   # you are the boss: your true form once your second phase has come
		return Lairs.face(str(ui.run.state["lair"]["boss"]), ui.game.players[0].get("half_fired", false))
	return HeroPanel.face(ui.game, side, str(_leads.get(side, "")))

# ---------- Ultimates and Chains (src/engine/heroics.gd, src/ui/ultimate_ui.gd) ----------
func _ult_meter(side, d) -> Variant:
	var u = ui.game.players[side].get("ult", {})
	if u.is_empty():
		return null
	var mine = side == ui.ME
	var can = mine and ui.game.can_ultimate(side) and not ui.watching
	var art = str(u.get("card", ""))
	var m = UltimateUI.Meter.new().setup(u, ui.db.art_file(art if ui.db.cards.has(art) else hero_face(side)), mine, can, d)
	var text = UltimateUI.words(u, mine)
	var pairs = TeamUI.TeamUlt.ready(ui.game, side)
	if not pairs.is_empty():
		m.team = true
		text = TeamUI.words(ui.game, side, pairs[0]) + "\n" + text
	m.tooltip_text = text
	m.mouse_entered.connect(ui._on_inspect.bind(text))
	m.pressed.connect(func(): use_ultimate(text) if mine else explain_ultimate(side, text))
	ui.ult_widgets[side] = m
	_mates(m, side, d)
	return m

# The champions who could combine with yours (src/engine/team_ult.gd): a small ring each on the Ultimate's shoulder.
var mates = {}   # "<side>:<card>" -> its ring, for the animation
func _mates(m, side, d):
	var kinds = TeamUI.shown(ui.game, side)
	var small = max(TeamUI.MATE_LEAST, d * TeamUI.MATE_PART)
	if side == ui.FOE:
		kinds = kinds.slice(0, 1)   # (a corner of its painting is all there is)
	for i in range(kinds.size()):
		var a = ui.game.players[side]["team"]["partners"][kinds[i]]
		var u = TeamUI.TeamUlt.on_board(ui.game, side, kinds[i])
		var can = TeamUI.TeamUlt.ready(ui.game, side).has(kinds[i])
		var w = TeamUI.Mate.new().setup(a, ui.db.art_file(ui.db.base_of(u["card"]) if u != null else a["card"]), u != null, can, side == ui.ME, small)
		w.name = "Partner%d_%d" % [side, i]
		m.add_child(w)
		w.position = TeamUI.spot(i, d, small)
		var text = TeamUI.words(ui.game, side, kinds[i])
		w.tooltip_text = text
		w.mouse_entered.connect(ui._on_inspect.bind(text))
		w.pressed.connect(open_team.bind(side, kinds[i]))
		mates["%d:%s" % [side, a["card"]]] = w

# Pressing the button (or its key): on touch the first tap opens a card that says what it does, so a stray thumb never
# spends it; its button (or a second tap on the Ultimate) lets it go.
func use_ultimate(text = ""):
	if ui.watching or not ui.game.can_ultimate(ui.ME):
		if text != "":
			explain_ultimate(ui.ME, text)
		return
	if is_instance_valid(ult_card) and ult_card.use.is_valid():
		ult_card.use.call()   # what the open card offers
		return
	var pairs = TeamUI.TeamUlt.ready(ui.game, ui.ME)
	if not pairs.is_empty():   # two ways to use it: the card asks which, mouse or touch
		open_team(ui.ME, pairs[0])
		return
	if Main.UITheme.touch and not is_instance_valid(ult_card):
		explain_ultimate(ui.ME, text)
		return
	let_go()

# with: the partner of a Team Ultimate, "" for your champion's own.
func let_go(with = ""):
	close_ultimate_card()
	var move = {"type": "ultimate", "player": ui.ME}
	if with != "":
		move["with"] = with
	ui._do(move)

# Who the Team Ultimates of this battle show (BattleFx more["team"]).
func _team_fx() -> Dictionary:
	var out = {"names": {}, "faces": {}, "roots": {}}
	for side in range(2):
		var t = ui.game.players[side].get("team", {})
		if t.is_empty():
			continue
		for kind in t["partners"]:
			var a = t["partners"][kind]
			var u = TeamUI.TeamUlt.on_board(ui.game, side, kind)
			out["names"][a["card"]] = "%s & %s" % [str(ui.db.cards.get(hero_face(side), {}).get("name", "")).get_slice(",", 0), a["name"]]
			out["faces"][a["card"]] = ui.db.art_file(ui.db.base_of(u["card"]) if u != null else a["card"])
		for u in ui.game.players[side]["board"]:
			if ui.game.is_champion(u):
				out["roots"][u["uid"]] = ui.db.champion_root(u["card"])
	return out

# The card of a pair: its move, what is still missing and, once both are ready, the choice between going together and
# your champion's own Ultimate.
func open_team(side, kind):
	var text = TeamUI.words(ui.game, side, kind)
	ui._on_inspect(text)
	if ui.ult_widgets[side] == null or not is_instance_valid(ui.ult_widgets[side]):
		return
	close_ultimate_card()
	var mine = side == ui.ME
	var a = ui.game.players[side]["team"]["partners"][kind]
	var ready = TeamUI.TeamUlt.ready(ui.game, side).has(kind)
	var can = mine and not ui.watching and ui.game.can_ultimate(side, kind)
	ult_card = UltimateUI.Card.new()
	ui.screen_root.add_child(ult_card)
	ult_card.setup(ui, ui.game.players[side]["ult"], mine, mine and not ui.watching and ui.game.can_ultimate(side), ui.ult_widgets[side], let_go.bind(kind), close_ultimate_card,
		{"name": a["move"]["name"], "text": a["move"]["text"], "state": TeamUI.state(ui.game, side, kind), "ready": ready, "can": can,
			"both": "WITH %s" % str(a["name"]).to_upper(), "alone": let_go})

var ult_card = null   # that card while it is open (UltimateUI.Card); a redraw takes it away with the page

func explain_ultimate(side, text):
	ui._on_inspect(text)
	if not Main.UITheme.touch or ui.ult_widgets[side] == null or not is_instance_valid(ui.ult_widgets[side]):
		return
	close_ultimate_card()
	var mine = side == ui.ME
	ult_card = UltimateUI.Card.new()
	ui.screen_root.add_child(ult_card)
	ult_card.setup(ui, ui.game.players[side]["ult"], mine, mine and ui.game.can_ultimate(side) and not ui.watching, ui.ult_widgets[side], let_go, close_ultimate_card)

func close_ultimate_card():
	if is_instance_valid(ult_card):
		ult_card.hide()
		ult_card.queue_free()
	ult_card = null

# The marks of this round's chain, under your mana.
func _chain_marks(box) -> Variant:
	var list = ui.game.players[ui.ME].get("chains", [])
	if list.is_empty() or ui.game.phase == "mulligan":
		return null
	var c = UltimateUI.Chain.new().setup(int(ui.game.players[ui.ME]["counters"].get("cards_played_round", 0)), list)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(c)
	return c

# The phone board with a bigger Screen edge space (Medium, Large) has no slack under the side columns: the Nexus
# orbs and the dial sit up to 28 px above the centre line instead of pushing the page past the screen.
func _side_lift() -> int:
	if Main.UITheme.upright:
		return 0
	return min(ui._extra_edge_height(), 28) if Main.UITheme.phone_battle else 0

func _spacer(box, h):
	var c = Control.new()
	c.custom_minimum_size.y = max(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(c)
	return c

# The side whose move it is: its plate is lit (not while choosing a mulligan or once the battle is over).
func plate_acting(side) -> bool:
	return ui.game != null and ui.game.phase != "over" and ui.game.phase != "mulligan" and ui.game.priority == side

func _light_plate(plate, pill, on, changed):
	var rim_off = Color(0.80, 0.82, 0.92, 0.35)
	var rim_on = Color(Main.PLATE_LIT, 1.0)
	pill.shadow_color = Color(Main.PLATE_LIT, 0.45)
	var animate = changed and ui.is_inside_tree() and ui.effects_level() != "off"
	var from = 0.0 if on else 1.0
	var to = 1.0 if on else 0.0
	var paint = func(v):
		pill.border_color = rim_off.lerp(rim_on, v)
		pill.shadow_size = int(round(10.0 * v))
	if not animate:
		paint.call(to)
		return
	paint.call(from)
	plate.create_tween().tween_method(paint, from, to, Main.PLATE_FADE)

func _side_plate(box, side):
	var pl = ui.game.players[side]
	var plate = PanelContainer.new()
	plate.name = "SidePlate%d" % side
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pill = Main.UITheme.box(Color(0.03, 0.045, 0.11, 0.9), Color(0.80, 0.82, 0.92, 0.35), 2, 12)   # a name plate, not a text box (UI pass 2026-12-11)
	var acting = plate_acting(side)
	var was = ui.plates_lit[side]
	ui.plates_lit[side] = acting
	_light_plate(plate, pill, acting, was != acting)
	pill.content_margin_left = 12
	pill.content_margin_right = 12
	pill.content_margin_top = 3
	pill.content_margin_bottom = 3
	plate.add_theme_stylebox_override("panel", pill)
	box.add_child(plate)
	var row = HBoxContainer.new()
	row.custom_minimum_size.y = 26
	row.add_theme_constant_override("separation", 6)
	plate.add_child(row)
	var region = side_region(side)
	if region != "":
		var crest = Main.RegionIcon.make(region, 22)
		crest.name = "PlateCrest%d" % side
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		crest.tooltip_text = region
		row.add_child(crest)
	var name = ui._add_label(row, side_name(side), 14)
	name.name = "PlateName%d" % side
	Main.UITheme.heading(name, 14, Main.UITheme.GOLD if pl["attack_token"] and ui.game.phase != "over" else Color("#efe6d6"), 1, 700)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.tooltip_text = name.text + ("\nHolds the attack token this round" if pl["attack_token"] and ui.game.phase != "over" else "")
	name.mouse_filter = Control.MOUSE_FILTER_PASS
	_plate_prestige(row, side)
	ui.tokens_seen[side] = pl["attack_token"] and ui.game.phase != "over"
	if pl.get("passed", false) or (ui.game.passes >= 1 and ui.game.priority != side and ui.game.phase == "main" and ui.game.stack.is_empty()):
		var passed = ui._add_label(row, "Passed", 10)
		passed.name = "Passed%d" % side
		passed.add_theme_color_override("font_color", Color("#c9cfe2"))
		var tag = Main.UITheme.box(Color(0.10, 0.12, 0.26, 0.9), Color(0.80, 0.82, 0.92, 0.35), 1, 8)
		tag.content_margin_left = 5
		tag.content_margin_right = 5
		passed.add_theme_stylebox_override("normal", tag)
		passed.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# The name on a side's plate: the enemy is the battle's name; you are your champion in an adventure, else your profile.
func side_name(side) -> String:
	if side == ui.FOE:
		var held = _grudge()
		if not held.is_empty():
			return str(held.get("name", ui.battle_name))   # its title stands on the painting (_grudge_title)
		return ui.battle_name if ui.battle_name != "" else "Enemy"
	if not ui.ai_enabled:
		return "Player %d" % (side + 1)
	if ui.run != null and ui.run.state.get("status", "") == "combat":
		if ui.run.state.has("lair"):
			return str(Lairs.boss(ui.run.state["lair"]["boss"])["name"])
		var cid = str(ui.run.state.get("champion_id", ""))
		if Main.PairRun.on(ui.run.state):
			return Main.PairSynergy.both(ui.db, Main.PairRun.champions(ui.run.state))
		if ui.db.champions.has(cid):
			return str(ui.db.champions[cid].get("name", "You"))
	var pn = str(ui.profile.get("name", "")) if ui.profile != null else ""
	return pn.capitalize() if pn != "" and pn != ui.PROFILE else "You"

# The region crest on a side's plate: the region of that side's first champion card (on the board, in hand, then
# in its deck), as the battle's music and painting pick theirs.
func side_region(side) -> String:
	var p = ui.game.players[side]
	for zone in ["board", "hand", "deck"]:
		for c in p.get(zone, []):
			var id = str(c.get("card", "")) if c is Dictionary else str(c)
			var data = ui.db.cards.get(Main.CardDB.base_of(id), {})
			if data.get("champion", false) and str(data.get("region", "")) != "" and Main.RegionIcon.has_icon(str(data["region"])):
				return str(data["region"])
	return ""

# Prestige on the name plates of an adventure battle (src/ui/prestige_badge.gd): YOU shows the champion's tier (or the
# run's prestige difficulty), ENEMY shows that difficulty only. Nothing outside runs or below Bronze.
func _plate_prestige(row, side):
	if ui.run == null or ui.run.state.get("status", "") != "combat" or ui.watching:
		return
	var cid = str(ui.run.state.get("champion_id", ""))
	var champ_tier = ui.progression.prestige_tier(cid) if ui.db.champions.has(cid) else 0
	var badge = null
	if side == ui.ME:
		var t = champ_tier if champ_tier > 0 else ui.run.prestige_tier()
		if t > 0:
			badge = Main.PrestigeBadge.make(t, str(ui.db.champions.get(cid, {}).get("region", "")), 22.0)
			badge.tooltip_text = "%s prestige" % Main.PrestigeBadge.PrestigeLook.Prestige.tier_name(t)
	elif ui.run.prestige_tier() > 0:
		badge = Main.PrestigeBadge.for_run(ui.run.prestige_tier(), 0, "", 22.0)
	if badge != null:
		badge.name = "PlatePrestige%d" % side
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(badge)

func _nexus_orb(side):
	var pl = ui.game.players[side]
	var orb = Main.HudWidgets.nexus(pl["nexus"], pl["max_nexus"], side == ui.FOE)
	if side == ui.ME and ui.ai_enabled:   # your Nexus style (Cosmetics); hotseat keeps the two classic colours
		var nl = ui.cosmetics().look("nexus") if ui.cosmetics() != null else {}
		if ui.girlfriend_on() and ui.cosmetics() != null:   # Girlfriend mode: the Heartlight Nexus
			nl = ui.cosmetics().items.get("nexus_heart", {}).get("look", nl)
		orb.tint = Color(str(nl.get("tint", "#4d9bff")))
		orb.shape = str(nl.get("shape", "gem"))
	ui.nexus_widgets[side] = orb
	if side == ui.FOE and ui.ai_enabled and not ui.watching:   # a boss phase still to come: marked on the enemy Nexus
		var ph = Main.EnemyIntent.phase(ui.game, ui.FOE)
		if not ph.is_empty():
			orb.phase_at = int(ph["at"])
			var names = []
			for e in ph["powers"]:
				names.append("%s: %s" % [e["name"], e["text"]])
			orb.tooltip_text += "\nAt %d health: %s" % [orb.phase_at, "\n".join(PackedStringArray(names))]
	if ui.game.phase == "mulligan":
		orb.modulate = Main.MULLIGAN_DIM   # astralab dims the table while you choose your opening hand
	# Siege spells can aim at a Nexus: it is a target like a unit (arrow snapping, drops, clicks)
	var nid = ui.game.nexus_id(side)
	ui.target_widgets[nid] = orb
	if ui._is_target(nid):
		orb.mark = "target"
	orb.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and ui.selected_hand != -1 and ui._is_target(nid):
			ui._pick_target(nid))
	return orb

func _table_dims():
	var d = Main.PHONE_TABLE if Main.UITheme.phone_battle else Main.PC_TABLE
	if Main.UITheme.upright and Main.UITheme.phone_battle:
		d = Main.UPRIGHT_TABLE
	ui.ENEMY_HAND_H = d["enemy_hand"]
	ui.BACK_H = d["back"]
	ui.LANE_H = d["lane"]
	ui.BAND_GAP = d["gap"]
	ui.TABLE_SEP = d["sep"]
	ui.BOARD_CARD = d["board_card"]
	ui.LANE_CARD = d["lane_card"]
	ui.HAND_CARD = Vector2(134, 188)
	ui.lanes_folded = false
	ui.hand_scale = 1.0
	ui.hand_strip = Main.PHONE_HAND_STRIP
	ui.BANDS = {}
	if Main.UITheme.phone_battle:
		if Main.UITheme.upright:
			_grow_upright_table()
		_share_phone_table()
	else:
		_grow_pc_table()
	if ui.BANDS.is_empty():
		ui.BANDS = {"foe_back": ui.BACK_H, "foe_lane": ui.LANE_H, "my_lane": ui.LANE_H, "my_back": ui.BACK_H}
	var b = ui.BANDS
	ui.CENTRE_Y = ui.ENEMY_HAND_H + b["foe_back"] + ui.BAND_GAP + b["foe_lane"] + 1
	ui.TABLE_H = ui.CENTRE_Y + 1 + b["my_lane"] + ui.BAND_GAP + b["my_back"]

# The phone table gives its height to what is on it (phone_table.gd): empty lanes fold for the hand and the back rows,
# an empty back row for the lanes. Not while you choose your opening hand (it lies on the open table), nor in a replay
# or on the board that is left when a battle is over.
func _share_phone_table():
	if ui.game == null or ui.game.phase == "mulligan" or ui.watching:
		return
	var pairs = ui.combat_pairs()
	if ui.game.phase == "over" and pairs.is_empty():
		return
	var board = ui._board_part()
	var upright = Main.UITheme.upright
	var p = PhoneTable.plan({"enemy_hand": ui.ENEMY_HAND_H, "back": ui.BACK_H, "lane": ui.LANE_H}, upright, {
		"fight": not lanes_can_fold(), "foe_empty": board.back_row_count(ui.FOE, pairs) == 0, "my_empty": board.back_row_count(ui.ME, pairs) == 0,
		"shared": MonsterUI.shows(ui) or not ui.game.field.is_empty(), "giant": ui.game.players[ui.FOE].has("giant"),
		"cards": max(board.back_row_count(ui.FOE, pairs), board.back_row_count(ui.ME, pairs)), "room": _table_w() - 24.0,
		"hand_widest": INF if upright else (_table_w() - 20.0) / max(1, ui.game.players[ui.ME]["hand"].size()) + 8.0},
		phone_spare())
	ui.lanes_folded = p["folded"]
	ui.hand_scale = p["hand"]
	ui.hand_strip = p["strip"]
	ui.ENEMY_HAND_H = p["enemy_hand"]
	ui.BANDS = {"foe_back": p["foe_back"], "foe_lane": p["foe_lane"], "my_lane": p["my_lane"], "my_back": p["my_back"]}
	ui.BACK_H = max(p["foe_back"], p["my_back"])
	ui.LANE_H = p["my_lane"]
	# upright three cards fill the row, sideways six nearly do
	ui.BOARD_CARD = PhoneTable.card(ui.BACK_H, PhoneTable.BACK_SHAPE, floor((_table_w() - 44) / 3.0) if upright else INF)
	if not ui.lanes_folded:
		ui.LANE_CARD = PhoneTable.card(ui.LANE_H, PhoneTable.LANE_SHAPE)

# What a sideways phone's screen has beyond the 600 px its table is made for: 120 on a 16:9 phone, more on a tablet.
func phone_spare() -> float:
	if Main.UITheme.upright or not ui.is_inside_tree():
		return 0.0
	return max(0.0, ui.size.y - Main.SettingsModel.PHONE_HEIGHT)

# The sideways phone board folds its lanes while they would stand empty: no attack being gathered or fought, no
# fight just ended still showing, not the opening hand (which is shown on the open table) or the end.
func lanes_can_fold() -> bool:
	if ui.game == null or ui.game.phase in ["mulligan", "over"] or ui.watching:
		return false
	return ui.game.attacks.is_empty() and ui.attack_group.is_empty() and ui.blocks.is_empty() and ui.combat_pairs().is_empty()

func _grow_upright_table():
	if not ui.is_inside_tree() or ui.size.y <= 0:
		return
	var table = ui.ENEMY_HAND_H + 10 + 2 * (ui.BACK_H + ui.BAND_GAP + ui.LANE_H) + 2
	var spare = ui.size.y - ui.edge_margins[1] - ui.edge_margins[3] - Main.UPRIGHT_REST - table
	if spare == 0:
		return
	var lane = min(Main.UPRIGHT_GROW["lane"], floor(spare * 0.25))
	var back = min(Main.UPRIGHT_GROW["back"], floor(spare * 0.25))
	if spare < 0:   # a short screen or a big Screen edge space: the bands give up some height instead
		lane = -min(27.0, ceil(-spare * 0.3))
		back = -min(14.0, ceil(-spare * 0.2))
	ui.LANE_H += int(lane)
	ui.BACK_H += int(back)
	ui.LANE_CARD = (ui.LANE_CARD * (ui.LANE_H - 10) / (ui.LANE_CARD.y)).floor()
	ui.BOARD_CARD = (ui.BOARD_CARD * (ui.BACK_H - 10) / (ui.BOARD_CARD.y)).floor()

# A PC window taller than the 800 px the table was laid out for (1080p and up lay the page out at the window's own
# height) gives its spare height to the table and the hand (UI review 2026-12-11: at 1920x1080 the hand strip held
# ~190 px of nothing while the units stayed small). Lanes, back rows and every card on them grow together; the
# bars and the right column keep their size. Outside the scene tree (tests) nothing grows.
const PC_GROW_MAX = 1.35   # the most the table and its cards grow
const GROUND_COLOUR = Color("#ffb070")    # living battlefields
const NIGHT_COLOUR = Color("#a9b8ff")     # day and night
const PORTENT_COLOUR = Color("#7fd6ff")   # portents (src/adventure/portents.gd), as on the map badge
func _grow_pc_table():
	if not ui.is_inside_tree() or ui.size.y <= 0 or (ui.game != null and ui.game.sandbox and ui.show_tools):
		return
	var avail = ui.size.y - ui.edge_margins[1] - ui.edge_margins[3]
	var bar = 34.0 + 8.0
	var table = ui.ENEMY_HAND_H + 2.0 * (ui.BACK_H + ui.BAND_GAP + ui.LANE_H) + 2.0 + 6.0 * ui.TABLE_SEP
	var hand = ui.HAND_CARD.y + Main.HAND_REST_Y + 6.0
	var spare = avail - bar - table - hand
	if spare <= 8.0:
		return
	# grow bands and hand by one factor: k * (table bands + hand) = their height + spare
	var growing = 2.0 * (ui.BACK_H + ui.LANE_H) + hand
	var k = min(PC_GROW_MAX, 1.0 + spare / growing)
	ui.BACK_H = int(floor(ui.BACK_H * k))
	ui.LANE_H = int(floor(ui.LANE_H * k))
	ui.BOARD_CARD = (ui.BOARD_CARD * k).floor()
	ui.LANE_CARD = (ui.LANE_CARD * k).floor()
	ui.HAND_CARD = (ui.HAND_CARD * k).floor()

func _build_table(box):
	box.add_theme_constant_override("separation", 0)
	_enemy_hand(box)
	var foe_back = _board_zone(box, ui.FOE, ui.BANDS["foe_back"], true)
	_spacer(box, ui.BAND_GAP)
	var foe_lane = _board_zone(box, ui.FOE, ui.BANDS["foe_lane"], false)
	# no round number under the opening hand: it peeked out beside the cards there (UX round 1)
	var line = Main.CentreLine.new().setup(0 if ui.game.phase in ["mulligan", "over"] else ui.game.round_num, not ui.combat_pairs().is_empty())
	line.last_round = int(ui.game.flee_round) if int(ui.game.flee_round) > 0 else MissionUI.Mission.last_round(ui.game)
	line.final = ui.game.stand_side != -1
	line.beam_on = ui.effects_level() == "full"
	line.set_process(line.beam_on)
	if ui.board_look().has("line"):
		line.tint = Color(str(ui.board_look()["line"]))
	box.add_child(line)
	var my_lane = _board_zone(box, ui.ME, ui.BANDS["my_lane"], false)
	_spacer(box, ui.BAND_GAP)
	var my_back = _board_zone(box, ui.ME, ui.BANDS["my_back"], true)
	ui.lane_rows = [my_lane, foe_lane] if ui.ME == 0 else [foe_lane, my_lane]
	ui.table_parts = {"foe_back": foe_back.get_parent(), "foe_lane": foe_lane.get_parent(), "my_lane": my_lane.get_parent(),
		"my_back": my_back.get_parent(), "line": line}
	var pairs = ui.combat_pairs()
	ui._fill_board(foe_back, ui.FOE, pairs)
	ui._fill_lane(foe_lane, ui.FOE, pairs)
	ui._fill_lane(my_lane, ui.ME, pairs)
	ui._fill_board(my_back, ui.ME, pairs)
	ui._fill_hand(box)

func _enemy_hand(box):
	var strip = Control.new()
	strip.custom_minimum_size.y = ui.ENEMY_HAND_H + 10
	strip.clip_contents = true
	ui.enemy_hand_strip = strip
	strip.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(strip)
	var n = ui.game.players[ui.FOE]["hand"].size()
	var step = 34.0
	var left = (_table_w() - (58 + step * max(0, n - 1))) / 2.0
	if ui.game.players[ui.FOE].has("giant") and not Main.UITheme.upright:   # a giant's plates stand in the middle: its hand to their left
		var room = (_table_w() - GiantUI.row_width(ui.game.players[ui.FOE]["giant"]["parts"].size())) / 2.0 - 12.0
		step = clampf((room - 58.0 - 8.0) / max(1, n - 1), 4.0, 34.0)
		left = 8.0
	strip.tooltip_text = "Enemy hand: %d card(s)" % n
	for i in range(n):
		var w = Main.CardWidget.new()
		w.custom_minimum_size = Vector2(58, 82)
		w.size = w.custom_minimum_size
		w.setup({"back": true})
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# the enemy holds its cards fanned towards you, a little over half of each showing below the top edge
		var t = (i - (n - 1) / 2.0) / max(1.0, (n - 1) / 2.0)
		w.position = Vector2(left + step * i, -36 - t * t * min(10.0, 2.5 * n))
		w.pivot_offset = Vector2(29, 0)
		w.rotation_degrees = -t * min(12.0, 2.2 * n)
		strip.add_child(w)

# A back row (framed, tinted for its side) or an attack lane (open, only a faint edge) holding one centred row.
func _board_zone(box, side, height, back):
	var look = ui.board_look()   # the board theme you wear (Cosmetics)
	var tint = Color(str(look.get("mine", "#7387f2"))) if side == ui.ME else Color(str(look.get("foe", "#b3668c")))
	var fill = Color(str(look.get("back_bg", "#080d24"))) if back else Color(str(look.get("lane_bg", "#05081a")))
	var panel = Main.TableSurface.new().setup(tint, fill, back, side == ui.FOE)
	panel.custom_minimum_size.y = height
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_child(panel)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10 if back else Main.LANE_GAP)
	panel.add_child(row)
	return row

# The right column is the dial: the enemy's deck at the top, then each side's attack-token moon and mana
# (enemy above, yours below) around the round button, which sits on the centre line. The prompt for your
# move and the secondary buttons go under it.
func _build_right(box):
	box.add_theme_constant_override("separation", 0)
	_deck_pile(box, ui.FOE)
	var ring_d = Main.PHONE_RING if Main.UITheme.phone_battle else 132.0
	var line_y = ui.CENTRE_Y
	if Main.UITheme.phone_battle:   # an empty back row of yours pushes the line down: the dial, with your buttons under it, stays
		var t = Main.PHONE_TABLE
		line_y = min(line_y, t["enemy_hand"] + t["back"] + t["gap"] + t["lane"] + 1 + phone_spare() / 2.0)
	_spacer(box, line_y - 66 - ring_d / 2 - 4 - 38 - _side_lift())
	box.add_child(_mana_row(ui.FOE))
	_spacer(box, 4)
	var p = _primary()
	var holder = CenterContainer.new()
	box.add_child(holder)
	var ring = Main.PassRing.new()
	ui.pass_ring_widget = ring
	ring.setup(p[0], p[1] != null and ui.game.error == "", p[2], ui.game.round_num)
	ring.custom_minimum_size = Vector2(ring_d, ring_d)
	if p[1] != null:
		ring.pressed.connect(func(): ui.sfx("dial"))
		ring.pressed.connect(p[1])
	holder.add_child(ring)
	_spacer(box, 4)
	box.add_child(_mana_row(ui.ME))
	# a sideways phone has no room for these two beside the attack buttons, so they step back while you line up a fight
	var roomy = not Main.UITheme.phone_battle or (ui.attack_group.is_empty() and ui.blocks.is_empty())
	if roomy:
		_chain_marks(box)
	_spacer(box, 6)
	var prompt = ui._add_label(box, _prompt(), 13, Main.PROMPT_COLOR)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.custom_minimum_size.x = Main.RIGHT_W
	fit_prompt(prompt, Main.RIGHT_W, Main.PHONE_PROMPT_H if Main.UITheme.phone_battle else Main.PROMPT_H)
	ui.prompt_label = prompt
	var stack_text = _stack_line()
	if stack_text.strip_edges() != "" and not Main.UITheme.phone_battle:   # (no room on a sideways phone, where the stack's cards say it)
		var st = ui._add_label(box, stack_text, 11, Color(0.75, 0.65, 1.0))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.custom_minimum_size.x = Main.RIGHT_W
	_spacer(box, 6)
	var controls = HFlowContainer.new()   # two small buttons side by side, so your deck still fits below
	controls.alignment = FlowContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("h_separation", 6)
	controls.add_theme_constant_override("v_separation", 6)
	controls.custom_minimum_size.x = Main.RIGHT_W
	box.add_child(controls)
	_build_controls(controls)
	if ui.ai_enabled and ui.game.phase != "over" and not Main.UITheme.phone_battle:   # (the phone board has it in the top bar)
		var apc = CenterContainer.new()
		apc.custom_minimum_size.x = Main.RIGHT_W
		apc.add_child(_auto_pass_toggle())
		controls.add_child(apc)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	var ult = _ult_meter(ui.ME, 90.0 if Main.UITheme.phone_battle else (80.0 if ui.size.y < 880.0 else 136.0)) if roomy else null
	if ult != null:   # your Ultimate in the corner, under your thumb on a phone
		ult.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(ult)
	_spacer(box, 6)
	if ult != null and Main.UITheme.phone_battle and ui.is_inside_tree() and ui.size.y > 0:
		# three prompt lines and a button beside it left too little: the Ultimate gives way, never the page
		var over = -ui.size.y + ui.edge_margins[1] + ui.edge_margins[3] + PHONE_BAR_H
		for c in box.get_children():
			if c == prompt:
				over += prompt_height(prompt, Main.RIGHT_W)
			elif c.has_meta("pile_words"):
				over += pile_height(c.get_meta("pile_words"))
			else:
				over += c.get_combined_minimum_size().y
		if over > 0.0:
			ult.custom_minimum_size = Vector2.ONE * maxf(ULT_LEAST, 90.0 - over)

func _auto_pass_toggle():
	var ap = CheckButton.new()
	ap.name = "AutoPass"
	ap.text = "AUTO PASS"
	ap.button_pressed = ui.auto_pass_on()
	ap.focus_mode = Control.FOCUS_NONE
	ap.tooltip_text = "Pass for me when I can't play a card or attack"
	var apf = Main.UITheme.ui_font(600, 2)
	if apf != null:
		ap.add_theme_font_override("font", apf)
	ap.add_theme_font_size_override("font_size", 12)
	ap.add_theme_color_override("font_color", Main.UITheme.GOLD if ui.auto_pass_on() else Main.UITheme.DIM)
	ap.toggled.connect(ui.set_auto_pass)
	return ap

static func fit_prompt(label, width, max_h = Main.PROMPT_H) -> int:
	var size = label.get_theme_font_size("font_size")
	while size > 9 and prompt_height(label, width, size) > max_h:
		size -= 1
	label.add_theme_font_size_override("font_size", size)
	return size

# How tall a label that wraps at `width` will be, before the page has laid it out.
static func prompt_height(label, width, size = -1) -> float:
	var font = label.get_theme_font("font")
	if size < 0:
		size = label.get_theme_font_size("font_size")
	var line = font.get_height(size)
	var lines = round(font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, width, size).y / line)
	return lines * line + (lines - 1) * label.get_theme_constant("line_spacing")

# How tall a deck's row will be once it is laid out: the pile, or the words beside it (their labels still claim to be
# very tall then, which made your Ultimate shrink to its least on every sideways phone).
static func pile_height(col) -> float:
	var h = 0.0
	for l in col.get_children():
		h += l.get_theme_font("font").get_height(l.get_theme_font_size("font_size")) + col.get_theme_constant("separation")
	return maxf(PILE_H + Main.DeckStack.ROOM.y, h)

# One side's attack-token moon and its mana (count, gem pips, spell-mana orbs).
func _mana_row(side):
	var pl = ui.game.players[side]
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.custom_minimum_size.y = 38
	var tok = Main.HudWidgets.token(pl["attack_token"], side == ui.FOE)
	ui.token_widgets[side] = tok
	var mw = Main.HudWidgets.mana(pl["mana"], pl["gems"], pl["spell_mana"])
	ui.mana_widgets[side] = mw
	mw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tok)
	row.add_child(mw)
	return row

func _deck_pile(box, side):
	var pl = ui.game.players[side]
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	# astralab's deck: a tilted stack floating over a soft glow (src/ui/deck_stack.gd)
	var pile = Main.DeckStack.new().setup(pl["deck"].size(), Vector2(48, PILE_H), -8.0 if side == ui.ME else 8.0)
	row.add_child(pile)
	ui.deck_piles[side] = pile
	if ui.game.phase == "mulligan":
		row.modulate = Main.MULLIGAN_DIM
	var col = VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", -4)
	row.add_child(col)
	var count = ui._add_label(col, str(pl["deck"].size()), 28)
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	Main.UITheme.heading(count, 28, Color.WHITE, 0, 800)
	var facts = ui._add_label(col, "deck  -  hand %d" % pl["hand"].size(), 11, Main.UITheme.DIM)
	facts.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.tooltip_text = "%s deck: %d card(s). Hand: %d. Tap to see %s." % ["Enemy" if side == ui.FOE else "Your", pl["deck"].size(), pl["hand"].size(),
		"the enemy's discard pile" if side == ui.FOE else "your draw pile and discard pile"]
	if side == ui.ME and pl.has("top_up"):
		row.tooltip_text += Main.DeckViewer.NEVER_DRY % int(pl["top_up"])
	# the discard pile's size under the pile: tap it to open the discard tab
	var gone = Main.DeckViewer.discard_size(pl)
	if gone > 0:
		var dl = ui._add_label(col, "discard %d" % gone, 11, Main.UITheme.DIM)
		dl.autowrap_mode = TextServer.AUTOWRAP_OFF
		dl.name = "DiscardCount%d" % side
		dl.mouse_filter = Control.MOUSE_FILTER_STOP
		dl.gui_input.connect(func(ev):
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
				dl.accept_event()
				toggle_deck_view("discard" if side == ui.ME else "enemy"))
	# cards that matter while they wait in the deck (Chimes, Charges, Hexes you planted...): how many are left
	_pile_line(row, col, Main.SeededCards.parts(ui.db, pl["deck"], side == ui.ME), Color(1.0, 0.86, 0.45), "Seeded%d" % side, "In the deck now")
	# your champions' own numbers (Worship, Releases, Wyrm feasts...): src/content/playstyle_counters.gd. Never the
	# enemy's: their counters would tell you about cards you cannot see.
	if side == ui.ME:
		_pile_line(row, col, Main.PlaystyleCounters.parts(ui.game, side), Color(0.62, 0.82, 1.0), "Tracker%d" % side, "Your champions")
	for l in col.get_children():   # (a label whose wrapping was just turned off reports 1 px until told: the upright tracker beside the deck got 34 px too many)
		l.update_minimum_size()
	row.set_meta("pile_words", col)
	row.name = "DeckPile%d" % side
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			toggle_deck_view("draw" if side == ui.ME else "enemy"))

func _pile_line(row, col, parts, colour, label_name, what):
	if parts.is_empty():
		return
	var l = ui._add_label(col, "", 11, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.name = label_name
	var size = l.get_theme_font_size("font_size")
	var room = Main.PILE_TEXT_W * max(1.0, size / 11.0)   # phone letters are bigger, and so is its column
	if Main.UITheme.phone_battle and not Main.UITheme.upright:   # (sideways it never makes the column wider than the lines above it: six units need the table's room)
		room = 0.0
		for other in col.get_children():
			if other != l:
				room = maxf(room, other.get_theme_font("font").get_string_size(other.text, HORIZONTAL_ALIGNMENT_LEFT, -1, other.get_theme_font_size("font_size")).x)
	l.text = fit_parts(parts, l.get_theme_font("font"), size, room)
	row.tooltip_text += "\n%s: %s." % [what, ", ".join(PackedStringArray(parts))]

# The first parts that fit `width` side by side (at least one, cut short with "..." if even that is too long).
static func fit_parts(parts, font, size, width) -> String:
	var text = ""
	for part in parts:
		var next = part if text == "" else text + "  " + part
		if font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			break
		text = next
	if text == "" and not parts.is_empty():
		text = str(parts[0])
		while text.length() > 4 and font.get_string_size(text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			text = text.substr(0, text.length() - 1)
		text = text.strip_edges() + "..."
	return text

func _build_overlays():
	ui.result_banner = null
	_danger_edges()
	var overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.screen_root.add_child(overlay)
	ui.aim = Main.AimLayer.new()
	ui.aim.host = ui
	ui.screen_root.add_child(ui.aim)
	if _my_choice():
		_choice_panel(overlay)
	ui.stack_view = null
	if not ui.game.stack.is_empty():
		ui.stack_view = Main.StackView.new().setup(ui, ui.game, ui.ME)   # spells waiting, as cards (the aim layer draws their arrows)
		var n = ui.game.stack.size()
		if n > ui.stack_seen and is_same(ui.fx_game, ui.game):
			var top = ui.game.stack[n - 1]
			var mine = int(top["player"]) == ui.ME
			ui.stack_view.arrive = {"index": n - 1, "mine": mine, "card": str(top["card"]),
				"from": ui.play_origin.get("rect", Rect2()) if mine and ui.play_origin.get("card", "") == str(top["card"]) else Rect2()}
		overlay.add_child(ui.stack_view)
	ui.stack_seen = ui.game.stack.size()
	# the answer window: what the enemy is doing and whether you hold an answer (answer_window.gd)
	var answer = Main.AnswerWindow.state(ui.game, ui.ME) if not ui.watching and ui.tutorial == null else {}
	if not answer.is_empty():
		overlay.add_child(Main.AnswerWindow.new().setup(ui, answer))
	ui.inspect_panel = Control.new()
	ui.inspect_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.inspect_panel.visible = false
	ui.inspect_panel.z_index = 20
	overlay.add_child(ui.inspect_panel)
	ui.inspect_label = null
	if ui.board_history_open:
		var hp = Main.BoardHistory.panel(ui, ui.board_log)
		hp.position = Vector2(_content_w() - Main.BoardHistory.PANEL_W - 4, 44)
		hp.size = Vector2(Main.BoardHistory.PANEL_W, max(300.0, ui.screen_root.size.y - 150.0))
		hp.custom_minimum_size = hp.size
		overlay.add_child(hp)
	if ui.deck_view_open:
		var dv = Main.DeckViewer.panel(ui, ui.game, ui.ME, ui.deck_view_tab)
		dv.position = Vector2(_content_w() - Main.DeckViewer.PANEL_W - 4, 44)
		dv.size = Vector2(Main.DeckViewer.PANEL_W, max(300.0, ui.screen_root.size.y - 150.0))
		dv.custom_minimum_size = dv.size
		overlay.add_child(dv)
	if ui.show_log:
		var logs = PanelContainer.new()
		logs.position = Vector2(_content_w() - 380, 44)
		logs.size = Vector2(380, 560)
		overlay.add_child(logs)
		var lv = VBoxContainer.new()
		logs.add_child(lv)
		var h = ui._add_label(lv, "BATTLE LOG", 13)
		Main.UITheme.caption(h)
		var log_scroll = ScrollContainer.new()
		log_scroll.custom_minimum_size = Vector2(348, 500)
		log_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		lv.add_child(log_scroll)
		var log_label = ui._add_label(log_scroll, _log_text(), 12)
		log_label.custom_minimum_size.x = 336
	if ui.game.sandbox and ui.show_state:
		var sp = PanelContainer.new()
		sp.position = Vector2(_content_w() - Main.RIGHT_W - 10 - _table_w(), 44)
		sp.size = Vector2(560, 600)
		overlay.add_child(sp)
		var sv = VBoxContainer.new()
		sp.add_child(sv)
		Main.UITheme.caption(ui._add_label(sv, "GAME STATE AND EFFECT QUEUE", 13))
		var ss = ScrollContainer.new()
		ss.custom_minimum_size = Vector2(528, 540)
		sv.add_child(ss)
		var st = ui._add_label(ss, ui.state_text(), 12)
		st.custom_minimum_size.x = 510
	talk_part()._speech_bubble(overlay)
	if ui.game.phase == "over":
		# the result over the table: a veil, a crest and VICTORY or DEFEAT across it (TableMoments.ResultScreen)
		# over the whole screen, with the way on as its own buttons (Thomas, 0.40: the old one covered only the table)
		var result = Main.TableMoments.result_of(ui.game, ui.ME)
		if ui.run != null and not ui.watching and RiskUI.RiskIt.fighting(ui.run):   # double or nothing
			result["line"] = RiskUI.result_line(result["win"])
		for f in result["feats"]:
			if f["text"] == "FLAWLESS":
				f["sub"] = _flawless_text()
		if ui.end_feats_for == ui.battle_serial:
			result["feats"] += ui.end_feats
		# (the overlay sits inside the screen's edge margins: the veil reaches out over them to the screen's edges)
		var full = Vector2(max(1280.0, ui.size.x), max(600.0, ui.size.y)) if ui.is_inside_tree() else Vector2(1280, 800)
		if Main.UITheme.upright:
			full = ui.size if ui.is_inside_tree() and ui.size.x > 0 else Vector2(600, 1067)   # (upright: 600 wide)
		var area = Rect2(Vector2(-ui.edge_margins[0], -ui.edge_margins[1]), full)
		result["over"] = _result_over(result)
		result["stats"] = Main.TableMoments.stats_of(ui.game, ui.ME)
		result["art"] = _result_art()
		result["under"] = ui.screen_root.get_children().filter(func(c): return c is Control and c != overlay and c.visible) + [ui.backdrop]
		result["colour"] = Main.RegionIcon.colour(_region_of_card(hero_face(ui.ME)))
		result["moves"] = ui.is_inside_tree() and ui.effects_level() != "off" and not Main.UITheme.reduced_motion
		var banner = Main.TableMoments.ResultScreen.new().setup(result, area, result_actions())
		banner.on_feat = note_feat
		overlay.add_child(banner)
		if ui.effects_level() != "off":
			banner.scale = Vector2(1.05, 1.05) if ui.effects_level() == "full" else Vector2.ONE
			banner.modulate.a = 0.0
			var t = banner.create_tween().set_parallel(true)
			banner.arrive_in(t)
			t.tween_property(banner, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			t.tween_property(banner, "modulate:a", 1.0, 0.3)
			banner.set_meta("tween", t)   # the finishing blow (battle_juice.gd) holds it back until it has played
		ui.result_banner = banner

# Who says what in battle: bosses, your champion, champions among themselves.
var talk = null
func talk_part():
	if talk == null:
		talk = BattleTalk.new(ui, self)
	return talk

# Your Nexus is low: the screen edges glow red, beating like a heart (still with reduced effects; none when off).
func _danger_edges():
	ui.danger_edges = null
	if ui.game == null or ui.game.phase == "over" or ui.effects_level() == "off":
		return
	var me = ui.game.players[ui.ME]
	var stand = LastStandUI.fighting(ui.game, ui.ME)
	var d = LastStandUI.EDGE_STRENGTH if stand else Main.BattleJuice.danger(int(me["nexus"]), int(me.get("max_nexus", me["nexus"])))
	if d <= 0.0:
		return
	var v = Main.BattleJuice.Danger.new()
	v.name = "DangerEdges"
	if stand:
		v.tint = LastStandUI.EMBER
	v.strength = d
	v.beat = ui.effects_level() == "full" and ui.is_inside_tree()
	v.z_index = 12
	v.bleed = ui.edge_margins
	v.size = Vector2(_content_w(), max(800.0, ui.size.y))
	ui.screen_root.add_child(v)
	v.start()
	if v.beat and ui.music != null and ui.music.layers != null:
		ui.music.layers.heart_beats.connect(v.pulse)
	ui.danger_edges = v

# Foresee and Conjure ask the player to pick a card; the battle waits until they do.
func _my_choice():
	return ui.game != null and not ui.game.choices.is_empty() and ui.game.choices[0]["player"] == ui.ME and ui.game.phase != "over"

const PHONE_CHOICE_K = 0.9
const PHONE_CHOICE_MID_Y = 282.0
func choice_layout(n: int, room: float) -> Dictionary:
	var size = Main.CHOICE_CARD
	var mid = Main.CHOICE_MID_Y
	if not Main.UITheme.phone_battle and ui.HAND_CARD.x > 134.0:
		# a grown PC table (a window taller than 800) grows the cards to pick from with it and keeps them on its
		# centre line (UI pass 27: 200 px cards looked small on a 1080p table)
		size = (size * (ui.HAND_CARD.x / 134.0)).floor()
		var t = Main.PC_TABLE
		mid += ui.CENTRE_Y - (t["enemy_hand"] + t["back"] + t["gap"] + t["lane"] + 1)
	elif Main.UITheme.phone_battle and not Main.UITheme.upright:
		# the sideways phone page is 600 tall: a little smaller and higher, so the cards end above the hand
		# (UI pass 27: at the PC's 382 they covered the top of the hand)
		size = (size * PHONE_CHOICE_K).floor()
		mid = PHONE_CHOICE_MID_Y
	var need = n * size.x + max(0, n - 1) * Main.CHOICE_GAP
	if need > room - 40.0:
		var k = max(0.55, (room - 40.0 - max(0, n - 1) * Main.CHOICE_GAP) / (n * size.x))
		size = (size * k).floor()
		need = n * size.x + max(0, n - 1) * Main.CHOICE_GAP
	if Main.UITheme.upright:
		mid = (ui.size.y if ui.is_inside_tree() and ui.size.y > 0 else 1067.0) * 0.45   # (upright: the middle of the screen)
	return {"card": size, "width": need, "left": (room - need) / 2.0, "top": mid - size.y / 2.0}

func _choice_panel(overlay):
	var ch = ui.game.choices[0]
	ui.choice_widgets = []
	var key = "%d|%s|%s" % [ui.game.history.size(), ch["kind"], str(ch["options"])]
	var animate = key != ui.choice_seen and ui.is_inside_tree() and ui.effects_level() != "off" and not Main.UITheme.reduced_motion
	if key != ui.choice_seen:
		ui.choice_seen = key
		if not animate:
			ui.sfx("rise")
	var shade = ColorRect.new()
	shade.name = "ChoiceShade"
	shade.color = Color(0, 0, 0, Main.CHOICE_SHADE)
	shade.position = Vector2(-ui.edge_margins[0], -ui.edge_margins[1])
	shade.size = Vector2(_content_w() + ui.edge_margins[0] + ui.edge_margins[2], max(800.0, ui.size.y))
	overlay.add_child(shade)
	var titles = {"top": "FORESEE", "create": "CONJURE", "path": "LEVEL UP: CHOOSE A PATH", "gambit": "GAMBIT", "rewrite": "REWRITE A CARD",
		"mode": _mode_title(ch)}
	var hints = {"top": "Pick the card to put on top of your deck.", "create": "Pick one to create in your hand.",
		"gambit": "Secretly call what the enemy does before Round End. If you are right, the Gambit pays.",
		"path": "Your champion is ready to level up. Pick the form it becomes.",
		"rewrite": "Pick the new wording. The card in your hand changes to it.",
		"mode": "Choose one. It happens at once."}
	var n = ch["options"].size()
	var lay = choice_layout(n, _content_w())
	var card_size = lay["card"]
	var top = float(lay["top"])
	var head = Control.new()
	head.name = "ChoiceHead"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.position = Vector2(0, top - 72)
	head.size = Vector2(_content_w(), 56)
	overlay.add_child(head)
	var title = ui._add_label(head, titles.get(ch["kind"], "PICK ONE"), 26)
	title.name = "ChoiceTitle"
	Main.UITheme.heading(title, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(_content_w(), 32)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("shadow_offset_y", 2)
	var hint = ui._add_label(head, hints.get(ch["kind"], "Pick one."), 14, Main.UITheme.TEXT)
	hint.name = "ChoiceHint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(0, 34)
	hint.size = Vector2(_content_w(), 20)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	for i in range(n):
		var holder = Control.new()
		holder.name = "ChoiceCard%d" % i
		holder.position = Vector2(float(lay["left"]) + i * (card_size.x + Main.CHOICE_GAP), top)
		holder.size = card_size
		overlay.add_child(holder)
		var id = ch["options"][i]
		var mode = ch["kind"] == "mode"
		var w = ui._card_widget(holder, _mode_info(ch, i) if mode else ui._card_info(id), "playable", card_size, false, _on_choose.bind(i),
			str(id) if mode else Main.CardView.details(ui.game, ui.ME, id))
		w.pivot_offset = card_size / 2.0
		ui.choice_widgets.append(w)
		if ch["kind"] == "path":
			var label = ui._add_label(holder, _path_label(ch, i), 15, Main.UITheme.GOLD)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.position = Vector2(0, card_size.y + 8)
			label.size = Vector2(card_size.x, 40)
			label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	ui.choice_rise = {}
	if animate:
		# hidden until the move's own animations (the spell flying in) are over: _start_choice_rise plays it in
		shade.modulate.a = 0.0
		head.modulate.a = 0.0
		for w in ui.choice_widgets:
			w.modulate.a = 0.0
		ui.choice_rise = {"shade": shade, "head": head, "cards": ui.choice_widgets.duplicate()}

# Plays the choice in once the battle's animations for this move are planned (called after _plan_fx).
func _start_choice_rise():
	if ui.choice_rise.is_empty():
		return
	var parts = ui.choice_rise
	ui.choice_rise = {}
	var wait = min(Main.BattleFx.duration(ui.last_fx_plan), Main.CHOICE_WAIT_MAX) if not ui.last_fx_plan.is_empty() else 0.0
	if wait > 0.0 and ui.is_inside_tree():
		ui.get_tree().create_timer(wait).timeout.connect(ui.sfx.bind("rise"))
	else:
		ui.sfx("rise")
	if is_instance_valid(parts["shade"]):
		parts["shade"].create_tween().tween_property(parts["shade"], "modulate:a", 1.0, Main.CHOICE_SHADE_IN).set_delay(wait)
	if is_instance_valid(parts["head"]):
		parts["head"].create_tween().tween_property(parts["head"], "modulate:a", 1.0, Main.CHOICE_SHADE_IN).set_delay(wait + Main.CHOICE_SHADE_IN * 0.5)
	for i in range(parts["cards"].size()):
		var w = parts["cards"][i]
		if not is_instance_valid(w):
			continue
		w.position.y = Main.CHOICE_RISE
		w.scale = Vector2(0.9, 0.9)
		var t = w.create_tween().set_parallel(true)
		var delay = wait + Main.CHOICE_SHADE_IN * 0.5 + i * Main.CHOICE_STAGGER
		Main.Motion.prop(t, w, "position", Vector2(0, Main.CHOICE_RISE), Vector2.ZERO, Main.CHOICE_IN, Main.Motion.CHOICE, delay)
		Main.Motion.prop(t, w, "scale", Vector2(0.9, 0.9), Vector2.ONE, Main.CHOICE_IN, Main.Motion.CHOICE, delay)
		t.tween_property(w, "modulate:a", 1.0, Main.CHOICE_IN * 0.6).set_delay(delay)

# Choose one (op choose_one): the name of the star or power that asks is the title...
func _mode_title(ch):
	var src = ui.db.ability_source(ch.get("power", "")) if str(ch.get("power", "")) != "" else null
	return str(src["name"]).to_upper() if src != null and str(src.get("name", "")) != "" else "CHOOSE ONE"

# ...and each option is a card face with its name, its rules and that star's picture.
func _mode_info(ch, i):
	var label = str(ch["options"][i])
	var cut = label.find(": ")
	var info = {"id": "", "name": label.substr(0, cut) if cut > 0 else label, "kind": "spell", "type": "spell",
		"keywords": [], "keyword_ids": [], "text": label.substr(cut + 2) if cut > 0 else "", "subtitle": "Choose one", "pill": "CHOOSE"}
	var src = ui.db.ability_source(ch.get("power", "")) if str(ch.get("power", "")) != "" else null
	if src != null:
		var file = Main.ArtFolder.find("powers", str(src["id"]).get_slice("^", 0))
		if file != "":
			info["art_file"] = file
		var champ = ui.db.champions.get(str(src.get("champion", "")), {})
		if champ.has("region"):
			info["region"] = champ["region"]
		info["rarity"] = src.get("rarity", "epic")
	return info

# The name of a level-up path offered in a choice (from the champion card's level_paths).
func _path_label(ch, i):
	var pid = ch["paths"][i]
	var u = ui.game.find_unit(ch.get("uid", -1))
	if u != null:
		for path in ui.game.card(u["card"]).get("level_paths", []):
			if str(path["id"]) == pid:
				return Main.CardView.path_name(path)
	return Main.CardView.path_name({"id": pid})

func _on_choose(i):
	ui._do({"type": "choose", "player": ui.ME, "index": i})

func _on_toggle_tools():
	ui.show_tools = not ui.show_tools
	_refresh()

func _on_toggle_state():
	ui.show_state = not ui.show_state
	_refresh()

func _tools_drawer(cols):
	var panel = PanelContainer.new()
	panel.custom_minimum_size.x = Main.TOOLS_W
	cols.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	Main.UITheme.caption(ui._add_label(v, "SANDBOX TOOLS", 13))
	var sides = HBoxContainer.new()
	v.add_child(sides)
	for side in [0, 1]:
		Main.UITheme.chip(ui._add_button(sides, "Bottom side" if side == ui.ME else "Top side", func(): ui.tool_side = side; _refresh()), ui.tool_side == side)
	if ui.tool_card == "" or not ui.db.cards.has(ui.tool_card):
		ui.tool_card = ui.db.content_card_ids()[0]
	var pick = OptionButton.new()
	pick.fit_to_longest_item = false
	pick.add_theme_font_override("font", ThemeDB.fallback_font)
	var ids = ui.db.content_card_ids()
	ids.sort_custom(func(a, b): return ui.db.cards[a]["name"] < ui.db.cards[b]["name"])
	for i in range(ids.size()):
		pick.add_item("%s  (%d)" % [ui.db.cards[ids[i]]["name"], ui.db.cards[ids[i]]["cost"]])
		pick.set_item_metadata(i, ids[i])
	pick.select(max(0, ids.find(ui.tool_card)))
	pick.item_selected.connect(func(i): ui.tool_card = pick.get_item_metadata(i))
	v.add_child(pick)
	var r1 = HBoxContainer.new()
	v.add_child(r1)
	_bar_button(r1, "To hand", func(): ui.sandbox_do("add_hand", ui.tool_side, {"card": ui.tool_card}))
	_bar_button(r1, "To board", func(): ui.sandbox_do("summon", ui.tool_side, {"card": ui.tool_card}))
	var r2 = HBoxContainer.new()
	v.add_child(r2)
	var nexus = SpinBox.new()
	nexus.min_value = 1
	nexus.max_value = 999
	nexus.value = ui.game.players[ui.tool_side]["nexus"]
	r2.add_child(nexus)
	_bar_button(r2, "Set Nexus", func(): ui.sandbox_do("set_nexus", ui.tool_side, {"value": int(nexus.value)}))
	var r3 = HBoxContainer.new()
	v.add_child(r3)
	var mana = SpinBox.new()
	mana.max_value = 10
	mana.value = ui.game.players[ui.tool_side]["gems"]
	r3.add_child(mana)
	_bar_button(r3, "Set mana", func(): ui.sandbox_do("set_mana", ui.tool_side, {"value": int(mana.value), "spell": 3}))
	var r4 = HFlowContainer.new()
	v.add_child(r4)
	_bar_button(r4, "Level up", func(): ui.sandbox_do("level_up", ui.tool_side))
	_bar_button(r4, "End round", func(): ui.sandbox_do("end_round", ui.tool_side))
	_bar_button(r4, "Clear board", func(): ui.sandbox_do("clear_board", ui.tool_side))
	var ai_box = CheckBox.new()
	ai_box.text = "AI plays the other side"
	ai_box.button_pressed = ui.ai_enabled
	ai_box.toggled.connect(func(on):
		ui.ai_enabled = on
		ui.battle_config["hotseat"] = not on
		if on:
			ui.ME = 0
			ui.FOE = 1
			ui._reset_animation_memory()
		ui._advance())
	v.add_child(ai_box)
	var r5 = HBoxContainer.new()
	v.add_child(r5)
	_bar_button(r5, "Reset", ui.sandbox_reset).tooltip_text = "Start this battle again with the same seed"
	_bar_button(r5, "Replay", ui.sandbox_replay).tooltip_text = "Start again and play back every action so far"
	if ui.show_tools and ui.sandbox_ui != null:
		_bar_button(r5, "Setup", ui.show_sandbox).tooltip_text = "Back to the sandbox battle setup"

# Adds what the last move did to board_log. A new battle starts it afresh; a rebuilt one (undo, Take back) keeps
# the entries of the moves it still has.
func _record_board():
	if not is_same(ui.board_game, ui.game):
		ui.board_game = ui.game
		ui.board_seen = ui.game.fx.size()
		var moves = ui.game.history.size()
		ui.board_log = [] if moves == 0 else ui.board_log.filter(func(e): return int(e.get("move", 0)) <= moves)
		ui.board_before = Main.BattleFx.snapshot(ui.game)
		return
	var after = Main.BattleFx.snapshot(ui.game)
	var events = ui.game.fx.slice(ui.board_seen)
	ui.board_seen = ui.game.fx.size()
	var mv = ui.game.history.size()
	for e in Main.BoardHistory.entries(ui.db, ui.board_before, after, events):
		e["move"] = mv
		ui.board_log.append(e)
	ui.board_before = after
	if ui.board_log.size() > Main.BoardHistory.MAX_ENTRIES:
		ui.board_log = ui.board_log.slice(ui.board_log.size() - Main.BoardHistory.MAX_ENTRIES)

func toggle_board_history():
	ui.board_history_open = not ui.board_history_open
	ui.deck_view_open = false   # the two panels share the right side
	ui.sfx("click")
	_refresh()

# The deck and discard panel (deck_viewer.gd): opened by tapping either deck pile, your discard count or the
# cards icon on the battle bar. `tab` opens it on that tab (a second tap on the same place closes it).
func toggle_deck_view(tab = ""):
	if tab != "" and ui.deck_view_open and tab != ui.deck_view_tab:
		ui.deck_view_tab = tab   # already open on another tab: switch to the one asked for
	else:
		ui.deck_view_open = not ui.deck_view_open
		if tab != "":
			ui.deck_view_tab = tab
	ui.board_history_open = false
	ui.sfx("click")
	_refresh()

func set_deck_view_tab(tab):
	ui.deck_view_tab = tab
	_refresh()

func _on_toggle_log():
	ui.show_log = not ui.show_log
	_refresh()

func _show_inspect(text, w, info = {}):
	if (is_instance_valid(ui.aim) and ui.aim.dragging) or ui.unit_drag.get("dragging", false):
		return   # no hover panels while a card is being dragged, from the hand or on the table
	# 2.6 playtest (Thomas, phone): a finger landing on a reward, shop or power card "hovered" it and the big card
	# stayed over the page (a finger never leaves), so the choices could not be picked. Off the battle board a tap
	# only picks; holding the finger shows the card, and letting go opens the full card view.
	if Main.UITheme.touch and ui.screen != "combat" and ui.touch_input != null and not ui.touch_input.holding:
		return
	# a finger landing on a unit's badge opens its list (battle_board.open_effects), not the hover card; holding still does
	if Main.UITheme.touch and ui.screen == "combat" and w is Main.CardWidget and ui.touch_input != null and not ui.touch_input.holding and ui.selected_hand == -1 and ui._board_part().pointer_on_badge(w):
		return
	ui._on_inspect(text)
	if not is_instance_valid(ui.inspect_panel) or text == "":
		return
	for child in ui.inspect_panel.get_children():
		child.queue_free()
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.inspect_panel.add_child(row)
	var preview_w = 0
	# on a phone the card blows up bigger (Thomas, 0.40: hand cards could not be read at a glance)
	var preview = Main.INSPECT_CARD_TOUCH if Main.UITheme.touch else Main.INSPECT_CARD
	# Realmsworn 2.0 (astralab): a hand card lifts and grows itself, so its keyword boxes stand right beside it
	# and no second copy of the card is shown; the details keep only what the card face does not say
	var lifted = _lifts_in_hand(w) or ui.choice_widgets.has(w)   # big choice cards show themselves too
	if lifted:
		text = hand_inspect_text(text, str(info.get("id", "")))
	if not lifted and not info.is_empty() and not info.get("back", false) and info.has("name"):
		var big = Main.CardWidget.new()
		big.name = "InspectCard"
		big.custom_minimum_size = preview
		big.size = big.custom_minimum_size
		big.setup(info, "none", false)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		big.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(big)
		preview_w = int(preview.x) + 10
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.custom_minimum_size.x = 280
	row.add_child(col)
	var shown = []
	for kw in info.get("keyword_ids", []):
		if ui.db.keywords.has(kw):
			col.add_child(_keyword_box(ui.db.keywords[kw]))
			shown.append(Main.CardView.keyword_line(ui.db, kw))
	# Keywords and rules words named in the card's text get a short explanation too (at most three).
	var extra = 0
	for e in Main.CardText.glossary(str(info.get("text", "")), ui.db.keywords):
		if extra < 3 and not info.get("keyword_ids", []).has(e.get("keyword_id", "")):
			col.add_child(_keyword_box(e))
			extra += 1
	# The card's items: each in a box with its round picture, like a keyword (the card shows only the pictures).
	var item_list = Main.ItemIcons.group(info.get("items", []), ui.db.items)
	for e in item_list:
		col.add_child(_item_box(e))
	# Cards it (or one of its items) creates, summons or transforms into, small, so the hover shows what it makes.
	var rel = related_cards(info)
	if not rel.is_empty():
		var flow = HFlowContainer.new()
		flow.name = "InspectRelated"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(flow)
		for rid in rel.slice(0, Main.INSPECT_RELATED_MAX):
			var rw = Main.CardWidget.new()
			rw.custom_minimum_size = Main.INSPECT_RELATED
			rw.size = Main.INSPECT_RELATED
			rw.setup(ui._card_info(rid), "none", false)
			rw.mouse_filter = Control.MOUSE_FILTER_IGNORE
			flow.add_child(rw)
	# The keyword and item boxes already explain these, so the details leave them out.
	var parts = []
	for para in text.split("\n\n"):
		if not item_list.is_empty():
			para = "\n".join(PackedStringArray(Array(para.split("\n")).filter(func(l): return not str(l).begins_with("Item: ") and not str(l).begins_with("Arrives with "))))
		if para.strip_edges() != "" and not shown.has(para) and not shown.has(para.trim_prefix("Gained ")):
			parts.append(para)
	text = "\n\n".join(PackedStringArray(parts))
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Main.UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.96), Main.UITheme.GOLD_DIM, Color(0, 0, 0, 0.6), 1, 10, 12))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = text.strip_edges() != ""
	col.add_child(panel)
	ui.inspect_label = ui._add_label(panel, text, 13)
	ui.inspect_label.custom_minimum_size.x = 256
	ui.inspect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Main.CardZoom.zoomable(ui.db, info):
		var hint = ui._add_label(col, "LET GO TO SEE THE FULL CARD" if Main.UITheme.touch else "RIGHT-CLICK FOR THE FULL CARD", 10, Main.UITheme.FAINT)
		hint.name = "ZoomHint"
		hint.add_theme_constant_override("outline_size", 4)   # it may stand over a card's picture
		hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var width = preview_w + 290
	if lifted:
		var r = lifted_hand_rect(w) if not ui.choice_widgets.has(w) else choice_card_rect(w)
		var x = r.end.x + 10 if r.end.x + 10 + width <= _content_w() else r.position.x - width - 10
		ui.inspect_panel.position = Vector2(clamp(x, 0, _content_w() - width), max(40.0, r.position.y))
		ui.inspect_panel.visible = true
		if ui.is_inside_tree() and ui.effects_level() != "off":
			# astralab's boxes fade in over 0.14 s once the card has lifted
			ui.inspect_panel.modulate.a = 0.0
			var ft = ui.inspect_panel.create_tween()
			ft.tween_property(ui.inspect_panel, "modulate:a", 1.0, 0.14).set_delay(0.1)
		else:
			ui.inspect_panel.modulate.a = 1.0
		_fit_inspect.call_deferred(row)
		return
	ui.inspect_panel.modulate.a = 1.0
	var gp = w.global_position - ui.screen_root.global_position
	var x = gp.x + w.size.x * w.scale.x + 16 if gp.x + w.size.x / 2 < _content_w() / 2.0 else gp.x - width - 16
	var y = clamp(gp.y - 60, 40, 772 - max(330.0, preview.y + 22))
	ui.inspect_panel.position = Vector2(clamp(x, 0, _content_w() - width), y)
	ui.inspect_panel.visible = true
	_fit_inspect.call_deferred(row)

# The cards a card's info makes: from its own effects (not its forms) and from the items it wears (card_refs.gd).
func related_cards(info) -> Array:
	var id = Main.CardForms.plain_id(ui.db, str(info.get("id", "")))
	if info.get("back", false) or not ui.db.cards.has(id):
		return []
	var forms = Main.CardForms.chain(ui.db, id).map(func(f): return f["id"])
	var out = Main.CardRefs.cards(ui.db, id, forms)
	for e in info.get("items", []):
		var iid = str(e.get("id", "")) if typeof(e) == TYPE_DICTIONARY else str(e)
		for rid in Main.CardRefs.cards(ui.db, iid, forms):
			if not out.has(rid):
				out.append(rid)
	return out

# A hand card that lifts and grows when hovered (not the opening hand's small lift).
func _lifts_in_hand(w) -> bool:
	return is_instance_valid(w) and ui.hand_widgets.has(w) and "small_lift" in w and not w.small_lift

# Where a hovered hand card ends up once lifted and grown (page coordinates): it grows about its bottom middle.
func lifted_hand_rect(w) -> Rect2:
	var home = w.lift_home if "lift_home" in w and w.lift_home != null else w.position
	# the hand rises as a whole while the pointer is on it (hand_peek_px), and the card lifts the rest of the way
	var base = ui.hand_holder.global_position if is_instance_valid(ui.hand_holder) and is_same(w.get_parent(), ui._hand_rise) else w.get_parent().global_position
	var peek = ui.hand_peek_px if is_same(w.get_parent(), ui._hand_rise) else 0.0
	var origin = base - ui.screen_root.global_position + home - Vector2(0, w.lift_by + peek)
	var k = w.hover_scale() if w.has_method("hover_scale") else Main.CardWidget.HAND_HOVER_SCALE
	var size = w.size * k
	return Rect2(origin + Vector2(w.size.x / 2.0 - size.x / 2.0, w.size.y - size.y), size)

# Where a hovered choice card stands (page coordinates): it grows a little about its middle.
func choice_card_rect(w) -> Rect2:
	var k = 1.07
	var size = w.size * k
	var origin = w.get_parent().global_position - ui.screen_root.global_position - (size - w.size) / 2.0
	return Rect2(origin, size)

# The hover details of a lifted hand card: the card itself shows its face, so only the rest is listed
# (items, level-up progress, counters, speed and rules notes).
func hand_inspect_text(text, id) -> String:
	if not ui.db.cards.has(id):
		return text
	var face = Main.CardView.face(ui.db, id)
	if not text.begins_with(face):
		return text
	var items = Main.CardView.join_lines(Main.CardView.item_lines(ui.db, ui.db.cards[id]))
	return (items + text.substr(face.length())).strip_edges()

# Once laid out, the hover panel is moved up if it would run off the bottom of the window.
func _fit_inspect(row):
	if not is_instance_valid(row) or not is_instance_valid(ui.inspect_panel):
		return
	var h = row.get_combined_minimum_size().y
	ui.inspect_panel.position.y = max(0.0, min(ui.inspect_panel.position.y, 772 - h))

# Battle redraws: the screen that was showing becomes the returned layer (on top, takes no clicks) and a new,
# empty screen_root takes its place. Moving the old screen's contents to another parent instead made every
# node leave and re-enter the tree, which cost about a third of each redraw.
func _swap_screen_root() -> Control:
	var old = ui.screen_root
	var fresh = MarginContainer.new()
	fresh.set_anchors_preset(Control.PRESET_FULL_RECT)
	for edge in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		fresh.add_theme_constant_override(edge, old.get_theme_constant(edge))
	ui.add_child(fresh)
	ui.move_child(fresh, old.get_index())   # under the old screen, in its place among the layers
	old.z_index = 30
	old.modulate.a = 1.0
	old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	ui.screen_root = fresh
	return old

func _refresh():
	if ui.screen != "combat":
		return
	# where each unit was drawn, so a unit that has just died can fade out in its old place
	var old_rects = {}
	for uid in ui.unit_widgets:
		var w = ui.unit_widgets[uid]
		if is_instance_valid(w) and w.is_inside_tree():
			old_rects[uid] = w.get_global_rect()
	# and each landmark, so one whose countdown runs out still has its last tick shown where it stood (flow_fx.gd)
	ui._land_rects = {}
	for uid in ui.target_widgets:
		var w = ui.target_widgets[uid]
		if not ui.unit_widgets.has(uid) and is_instance_valid(w) and w.is_inside_tree():
			ui._land_rects[uid] = w.get_global_rect()
	ui.unit_widgets = {}
	ui.nexus_widgets = [null, null]
	ui.hero_widgets = [null, null]
	ui.guard_widgets = [null, null]
	ui.giant_widgets = {}
	ui.mission_widget = null
	ui.plan_widget = null
	ui.monster_widget = null
	ui.ult_widgets = [null, null]
	mates = {}
	ui.hand_widgets = []
	ui.choice_widgets = []
	ui.target_widgets = {}
	ui.spot_tiles = []
	# The old screen stays on top until the new one has been laid out and its animations have taken hold,
	# so nothing jumps for a frame (dead units vanishing, survivors in their new slots).
	var stale = null
	if ui.is_inside_tree() and ui.effects_level() != "off" and not ui.fx_before.is_empty() and is_same(ui.fx_game, ui.game):
		stale = _swap_screen_root()
	ui.preview = {} if ui.watching else Main.CombatPreview.predict(ui.game, ui.ME, ui.attack_group, ui.blocks, ui._board_part().attack_entries())
	_record_board()
	ui._keep_fight_lane()
	ui._clear_screen()
	if stale != null:
		ui.screen_root.modulate.a = 0.0   # the new screen shows when the old one goes
	ui.set_mood("battle")
	if ui.phone_board_wanted() != Main.UITheme.phone_battle:
		ui.fit_canvas()   # from a sandbox battle straight into a normal one (or back): the screen did not change
	_table_dims()
	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 4)
	ui.screen_root.add_child(layout)
	_top_bar(layout)
	if Main.UITheme.upright:
		_build_upright(layout)   # the upright phone layout: one column, enemy on top, your side under your thumb
	else:
		_build_columns(layout)
	# the framed table under it all (PoC layout): shelves, the slate field in its frame, the gold centre bar
	var bt = Main.BattleTable.new().setup(ui.table_parts, Main.UITheme.phone_battle, plate_acting(ui.ME))
	bt.slot = ui.BOARD_CARD
	bt.land = Main.BattleFx.Weather.land_named(ui.battle_land())
	ui.screen_root.add_child(bt)
	ui.screen_root.move_child(bt, 0)
	_build_ground()
	_giant(bt, layout)
	if MonsterUI.shows(ui):   # a wild monster between the two sides
		ui.monster_widget = MonsterUI.Plate.new().setup(ui, layout.find_child("UprightRoom", true, false))
	ui.table_node = bt
	Main.BattleFx.Scars.lay(bt, ui.battle_serial)   # the cracks and scorches of this fight
	_build_overlays()
	if ui.battle_menu_open and is_same(ui.battle_menu_game, ui.game):
		_add_battle_menu()   # over everything else on the table
	else:
		ui.battle_menu_open = false
	if ui.tutorial != null:
		ui._tutorial_panel()
	ui._sounds_from_changes()
	Main.BattleFx.LivingHand.wake(ui, ui.is_inside_tree() and ui.effects_level() == "full")
	if ui.selected_hand != -1:
		Main.BattleFx.LivingHand.glow(ui, ui.selected_hand)
	Main.BattleFx.Camera.on_page(ui.screen_root, ui.backdrop)
	_plan_fx(old_rects, stale)
	var over = ui.game.phase == "over"
	Main.BattleFx.MoodLight.play(bt, ui.backdrop, ui.battle_serial, (1.0 if ui.game.winner == ui.ME else -1.0) if over and ui.game.winner >= 0 else Main.BattleFx.MoodLight.balance(ui.game, ui.ME),
		Main.BattleFx.core_duration(ui.last_fx_plan) * 0.7)
	if stale == null:
		_weather()
	_start_choice_rise()
	_remember_state()
	if ui.is_inside_tree() and ui.effects_level() != "off":
		_prefetch_fx.call_deferred(ui.game)
	if not ui.intro.is_empty():
		if ui.is_inside_tree() and ui.effects_level() == "full":
			_show_intro(ui.intro)
		ui.intro = {}
	ui.render_count += 1
	lethal.watch()   # the enemy's next attack could defeat you, or one of yours wins (lethal_ui.gd)

# Living battlefields (src/engine/battlefield.gd): the lanes' ground right over the table, their words over the lanes.
func _build_ground():
	if ui.game.field.is_empty() or ui.game.phase == "mulligan":
		return
	var pairs = ui.combat_pairs()
	var moving = ui.effects_level() == "full" and not Main.UITheme.reduced_motion
	for words in ([false] if ui.game.phase == "over" else [false, true]):
		var v = BattlefieldView.new()
		ui.screen_root.add_child(v)
		if not words:
			ui.screen_root.move_child(v, 1)
			ui.ground_view = v
		v.setup(ui.game, ui.table_parts, words, pairs, moving, ui.lanes_folded)
		for lane in range(Battlefield.LANES):
			v.card_w[lane] = ui._board_part().lane_card_size(v.fights[lane], true).x

# Game feel (round 22): the paintings the next moves may show start loading on loader threads after each redraw, so
# a first countdown tick, level-up, keyword moment or region cast doesn't load its painting in the frame it plays
# (a 1024 px sheet took 7-11 ms on the main thread, a phone several times that). Only what the board shows: your hand,
# both boards and their landmarks (the enemy's hand stays unseen). PaintedFx.prefetch keeps it inside the cache budget.
func _prefetch_fx(g):
	if g == null or not is_same(g, ui.game) or ui.screen != "combat":
		return
	var Painted = Main.BattleFx.Painted
	var els = []
	var cards = []
	var kws = []
	for p in [0, 1]:
		for l in g.players[p]["landmarks"]:
			cards.append(str(l["card"]))
			if int(l.get("countdown", -1)) > 0:
				els.append_array(Painted.elements_of(["countdown_tick", "countdown_done"]))
		for u in g.players[p]["board"]:
			cards.append(str(u["card"]))
			kws.append_array(g.keywords_of(u))
	var roots = []
	for id in cards + g.players[ui.ME]["hand"]:
		var root = g.db.champion_root(id)
		if root != "" and not roots.has(root):
			roots.append(root)
	if not roots.is_empty():
		els.append_array(Painted.elements_of(["level_up"]))
		for root in roots:
			els.append(Painted.champion_element(root))
	for id in g.players[ui.ME]["hand"] + cards:
		els.append_array(Main.BattleFx.Entrance.elements(_region_of_card(id)))   # its entrance (card_entrance.gd)
		var sig = Main.BattleFx.Signature.way_of(ui.db, Main.CardDB.base_of(id)) if Main.BattleFx.Drama.on() else {}
		if not sig.is_empty():
			els.append_array(Main.BattleFx.Signature.elements(sig["way"], _region_of_card(id)))   # and a legendary's own (drama/signature.gd)
		kws.append_array(g.db.cards.get(g.db.base_of(id), {}).get("keywords", []))
	for kw in kws:
		els.append(Painted.own_painting({"id": kw}))
	for p in [0, 1]:   # a Nexus nearly gone: the other side's final blow (drama/finishers.gd) may be next, so it goes first
		if g.players[p]["nexus"] <= 10 and Main.BattleFx.Drama.on():
			var last = g.db.champion_root(hero_face(1 - p))
			if last != "":
				els = Main.BattleFx.Finishers.elements(last, _region_of_card(last)) + els
	Painted.prefetch(els, 0.75, 3)

# A giant boss (src/ui/giant_ui.gd): its painting under the table's glass, its parts' plates along the top.
# (layout: this redraw's own page; screen_root may still hold the last one, whose controls are about to go.)
func _giant(table_glass, layout):
	var g = ui.game.players[ui.FOE].get("giant", {})
	if g.is_empty():
		var beast = BountyUI.in_battle(ui)   # a monster of the bounty board stands there too
		if not beast.is_empty():
			table_glass.clear = true
			var den = BountyUI.beast(ui, beast["id"])
			ui.screen_root.add_child(den)
			ui.screen_root.move_child(den, 0)
		return
	table_glass.clear = true
	var painting = GiantUI.Painting.new().setup(ui, str(g["id"]), g)
	ui.screen_root.add_child(painting)
	ui.screen_root.move_child(painting, 0)
	var row = GiantUI.Row.new().setup(ui, ui.enemy_hand_strip, layout.find_child("BattleBar", true, false), layout.find_child("UprightRoom", true, false))
	ui.screen_root.add_child(row)
	ui.giant_widgets = {"painting": painting, "row": row}

# The sideways battle: the side columns (menu, Nexus gems, your deck and plate | the enemy's deck, mana and the
# dial) either side of the table, the hand under the table.
func _build_columns(layout):
	var cols = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	layout.add_child(cols)
	if ui.game.sandbox and ui.show_tools:
		_tools_drawer(cols)
	var left = VBoxContainer.new()
	left.custom_minimum_size.x = Main.LEFT_W
	cols.add_child(left)
	var table = VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", ui.TABLE_SEP)
	cols.add_child(table)
	var right = VBoxContainer.new()
	right.custom_minimum_size.x = Main.RIGHT_W
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
	_build_left(left)
	# (big phone letters beside your deck can make the column wider: six pairs in the lanes ran 6 px off the page)
	ui.left_extra = 0.0
	for c in cols.get_children():   # (the sandbox's drawer is a little wider than its TOOLS_W too)
		if ui.is_inside_tree() and c != table and c != right:   # (outside the scene tree sizes are not real yet)
			ui.left_extra += maxf(0.0, c.get_combined_minimum_size().x - (Main.LEFT_W if c == left else Main.TOOLS_W))
	_build_table(table)
	_build_right(right)

func _build_upright(layout):
	var foe = HBoxContainer.new()
	foe.name = "UprightFoe"
	foe.add_theme_constant_override("separation", 10)
	layout.add_child(foe)
	_hero(foe, ui.FOE, 112.0, 210.0)
	var foe_ult = _ult_meter(ui.FOE, 64.0)   # a boss's Ultimate beside its hero
	if foe_ult != null:
		foe_ult.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		foe.add_child(foe_ult)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foe.add_child(gap)
	var foe_side = VBoxContainer.new()
	foe_side.name = "UprightFoeSide"
	foe_side.add_theme_constant_override("separation", 4)
	foe.add_child(foe_side)
	foe_side.add_child(_mana_row(ui.FOE))
	_deck_pile(foe_side, ui.FOE)
	var room = Control.new()
	room.name = "UprightRoom"
	room.size_flags_vertical = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(room)
	if not ui.game.mission.is_empty():
		_mission_strip(room, 0)
	elif SchemeUI.showing(ui.game, ui.ME):
		_scheme_strip(room, 0)
	elif PlanUI.showing(ui.game):
		_plan_strip(room, 0)
	elif TideUI.showing(ui.game):
		_tide_strip(room, 0)
	var table = VBoxContainer.new()
	table.name = "UprightTable"
	table.add_theme_constant_override("separation", ui.TABLE_SEP)
	layout.add_child(table)
	_build_table(table)
	var mine = HBoxContainer.new()
	mine.name = "UprightMine"
	mine.add_theme_constant_override("separation", 8)
	layout.add_child(mine)
	var hero = _hero(mine, ui.ME, 150.0, Main.UPRIGHT_ORB_W)
	hero.size_flags_vertical = Control.SIZE_FILL
	var b = VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 2)
	mine.add_child(b)
	b.add_child(_mana_row(ui.ME))
	_chain_marks(b)
	var text_w = _content_w() - Main.UPRIGHT_ORB_W - Main.UPRIGHT_RING - 16 - 8
	_prompt_block(b, text_w, Main.PHONE_PROMPT_H)
	var low_gap = Control.new()
	low_gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	low_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(low_gap)
	var low = HBoxContainer.new()
	low.add_theme_constant_override("separation", 8)
	b.add_child(low)
	_deck_pile(low, ui.ME)
	# your champions' level-up progress, in the width the deck leaves: three or four portraits stand closer together
	# (they pushed the round button and the whole page 48 px past the edge)
	low.add_child(Main.ChampionTracker.new().setup(ui.game, ui.ME, upright_tracker_room(_content_w(), low.get_combined_minimum_size().x)))
	var c = VBoxContainer.new()
	c.add_theme_constant_override("separation", 4)
	mine.add_child(c)
	var holder = CenterContainer.new()
	c.add_child(holder)
	holder.add_child(_pass_ring(Main.UPRIGHT_RING))
	var ult = _ult_meter(ui.ME, 88.0)
	if ult != null:
		ult.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(ult)

# What an upright phone's lower row has for the champion tracker: the page less the Nexus panel, the round button, the
# three gaps and the deck.
static func upright_tracker_room(content_w: float, deck_w: float) -> float:
	return maxf(Main.ChampionTracker.BADGE_W, content_w - Main.UPRIGHT_ORB_W - Main.UPRIGHT_RING - 24.0 - deck_w)

# The round button (the dial): its words and what pressing it does come from _primary().
func _pass_ring(ring_d) -> Control:
	var p = _primary()
	var ring = Main.PassRing.new()
	ui.pass_ring_widget = ring
	ring.setup(p[0], p[1] != null and ui.game.error == "", p[2], ui.game.round_num)
	ring.custom_minimum_size = Vector2(ring_d, ring_d)
	if p[1] != null:
		ring.pressed.connect(func(): ui.sfx("dial"))
		ring.pressed.connect(p[1])
	return ring

# The prompt for your move, the spells waiting and the small buttons (Clear, Pass instead), `width` wide.
func _prompt_block(box, width, max_h):
	var prompt = ui._add_label(box, _prompt(), 13, Main.PROMPT_COLOR)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.custom_minimum_size.x = width
	fit_prompt(prompt, width, max_h)
	ui.prompt_label = prompt
	var stack_text = _stack_line()
	if stack_text.strip_edges() != "":
		var st = ui._add_label(box, stack_text, 11, Color(0.75, 0.65, 1.0))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		st.custom_minimum_size.x = width
	var controls = HFlowContainer.new()
	controls.name = "BattleControls"
	controls.alignment = FlowContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("h_separation", 6)
	controls.add_theme_constant_override("v_separation", 6)
	controls.custom_minimum_size.x = width
	box.add_child(controls)
	_build_controls(controls)
	return controls

# Width inside the screen margins: 1252 on the 1280-wide layout, more on wide phones (TouchInput.layout_size).
func _content_w():
	return ui._content_w()

func _table_w():
	if Main.UITheme.upright:
		return _content_w()
	return _content_w() - Main.LEFT_W - ui.left_extra - Main.RIGHT_W - 20 - ((Main.TOOLS_W + 10) if ui.game != null and ui.game.sandbox and ui.show_tools else 0)

func _bar_button(parent, text, callback):
	var b = ui._add_button(parent, text, callback)
	var f = Main.UITheme.ui_font(600, 2)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 12)
	b.custom_minimum_size = Vector2(96, 30)
	return b

func toggle_battle_menu():
	ui.battle_menu_open = not ui.battle_menu_open
	ui.battle_menu_game = ui.game
	for c in ui.screen_root.get_children():
		if c.name == "BattleMenu":
			c.hide()
			c.queue_free()
	if ui.battle_menu_open and ui.screen == "combat":
		_add_battle_menu()

func _add_battle_menu():
	for c in ui.screen_root.get_children():
		if c.name == "BattleMenu":
			c.name = "BattleMenuOld"   # a closing one waits to be freed: the new one keeps the name
	ui.screen_root.add_child(Main.BattleMenu.panel(ui))

func battle_speed_label():
	return str(Main.SettingsModel.value(ui.profile.get("settings", {}), "battle_speed"))

func _top_bar(box):
	var bar = HBoxContainer.new()
	bar.name = "BattleBar"
	ui.battle_bar = bar
	bar.add_theme_constant_override("separation", 8)
	box.add_child(bar)
	var menu_row = HBoxContainer.new()
	menu_row.name = "BattleMenuRow"
	menu_row.add_theme_constant_override("separation", 4 if Main.UITheme.phone_battle else 8)
	bar.add_child(menu_row)
	Main.BattleMenu.bar_left(ui, menu_row)
	if ui.game.sandbox:
		Main.UITheme.primary(_bar_button(bar, "Close tools" if ui.show_tools else "Tools", _on_toggle_tools))
		_bar_button(bar, "Hide state" if ui.show_state else "State", _on_toggle_state).tooltip_text = "Inspect the game state and the effect queue"
	# The title, chips and seed sit in a clipped box: however many chips there are, the bar can never push the
	# screen wider than the window (on a 1280-wide screen an enemy effect chip pushed the right column off it).
	var rest_box = Control.new()
	rest_box.name = "BarRest"
	rest_box.clip_contents = true
	rest_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest_box.custom_minimum_size.y = 30
	bar.add_child(rest_box)
	var rest = HBoxContainer.new()
	rest.add_theme_constant_override("separation", 8)
	rest.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rest_box.add_child(rest)
	var title = ui._add_label(rest, "", 13)   # the enemy's plate names the battle now: a spacer that keeps the chips centred
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.tooltip_text = title.text   # a squeezed title ends in "...": the whole name shows on hover or a held finger
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	LastStandUI.chip(ui, rest, ui.ME)
	_effect_chip(rest)
	_intent_chip(rest)
	_night_chip(rest)
	GoalUI.battle_chip(ui, rest)
	_trial_chip(rest)
	_risk_chip(rest)
	_portent_chip(rest)
	HeistUI.battle_chip(ui, rest)
	_battlefield_chip(rest)
	_monster_chip(rest)
	_golden_chip(rest)
	ui._puzzle_chip(rest)
	_din_chip(rest)
	_gambit_chip(rest)
	_move_chip(rest)
	_surge_chip(rest)
	SmallLandsUI.chips(ui, rest)
	_snare_chip(rest)
	_season_chip(rest)
	_song_chip(rest)
	if ui.game.sandbox:
		var seed_label = ui._add_label(rest, "Seed %d  -  step %d" % [ui.seed_used, ui.game.history.size()], 11, Main.UITheme.FAINT)
		seed_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		seed_label.custom_minimum_size.x = 130
		seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if Main.UITheme.phone_battle and ui.ai_enabled and ui.game.phase != "over":
		bar.add_child(_auto_pass_toggle())   # the phone board: the right column has no room left for it
	Main.BattleMenu.bar_right(ui, bar)
	_merge_rules(rest)
	if not ui.game.mission.is_empty() and not Main.UITheme.upright:
		_mission_strip(bar, menu_row.get_index() + 1)
	elif SchemeUI.showing(ui.game, ui.ME) and not Main.UITheme.upright:
		_scheme_strip(bar, menu_row.get_index() + 1)
	elif PlanUI.showing(ui.game) and not Main.UITheme.upright:
		_plan_strip(bar, menu_row.get_index() + 1)
	elif TideUI.showing(ui.game) and not Main.UITheme.upright:
		_tide_strip(bar, menu_row.get_index() + 1)
	_fold_info_chips(bar, rest_box, rest)

# Rules that hold for this whole battle (clean-up 2026-12-23): two or more of them stand in one pill, "BATTLE RULES 3",
# with a small gem in each one's colour; a hover or tap lists them all. Up to five wordy chips stood side by side, and
# they never change during the battle. What does change (the enemy's next move, a golden foe's last round) keeps its own.
const RULE_CHIPS = ["EffectChip", "NightChip", "TrialChip", "RiskChip", "PortentChip", "BattlefieldChip", "AlarmChip"]
func _merge_rules(rest) -> Variant:
	var rules = rest.get_children().filter(func(c): return RULE_CHIPS.has(str(c.name)) and not c.get_meta("urgent", false))
	if rules.size() < 2:
		_one_warning(rest)
		return null
	var at = rules[0].get_index()
	var pill = _joined_chip(rest, rules, "RulesPill", "BATTLE RULES")
	rest.move_child(pill, at)
	return pill

# "ENEMY EFFECT: BANDAGES" beside "ROUND END: BANDAGES" said one thing twice: the warning stays.
func _one_warning(rest):
	var effect = rest.get_node_or_null("EffectChip")
	var intent = rest.get_node_or_null("IntentChip")
	if effect == null or intent == null:
		return
	var src = ui.db.ability_source(ui.battle_effect)
	if src != null and intent.text.ends_with(": " + str(src["name"]).to_upper()):
		rest.remove_child(effect)
		effect.queue_free()

# One chip in place of `chips`: `words`, a gem in the colour of each, and every text on hover or tap.
func _joined_chip(rest, chips: Array, id: String, words: String) -> Button:
	var texts = []
	var inks = []
	for c in chips:
		texts.append(c.tooltip_text)
		if c.has_meta("inks"):
			inks.append_array(c.get_meta("inks"))
		else:
			inks.append(c.get_theme_color("font_color"))
		rest.remove_child(c)
		c.queue_free()
	var chip = Button.new()
	chip.name = id
	chip.text = words
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	var gems = Gems.new()
	gems.inks = inks
	chip.set_meta("inks", inks)
	for st in ["normal", "pressed", "hover", "hover_pressed"]:
		var sb = chip.get_theme_stylebox(st).duplicate()
		sb.content_margin_left = 14.0 + inks.size() * Gems.STEP
		chip.add_theme_stylebox_override(st, sb)
	chip.add_child(gems)
	gems.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text = "\n\n".join(PackedStringArray(texts))
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	rest.add_child(chip)
	return chip

# The gems at the left of a joined chip, one per text behind it.
class Gems extends Control:
	const STEP = 13.0
	var inks = []
	func _init():
		name = "Gems"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		for i in range(inks.size()):
			var c = Vector2(15.0 + i * STEP, size.y / 2.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), inks[i])

# The battle's mission (src/ui/mission_ui.gd): in the top bar beside the menu buttons, as wide as the chips leave it, or
# upright across the free band over the enemy's hand.
func _mission_strip(parent, place: int):
	ui.mission_widget = _bar_strip(parent, place, MissionUI.make(ui.game, Main.UITheme.upright), MissionUI, MissionUI.words(ui.game))

# A boss's plan (src/ui/plan_ui.gd) in the same place: no boss has a mission. What its powers do anyway (the intent
# chip, away while a plan is coming) is told with it.
func _plan_strip(parent, place: int):
	var text = PlanUI.words(ui.game)
	if ui.ai_enabled and not PlanUI.EnemyPlans.coming(ui.game).is_empty():
		var s = Main.EnemyIntent.summary(ui.game, ui.FOE)
		if not s.is_empty():
			text += "\n\nIts powers\n" + Main.EnemyIntent.describe(s)
	ui.plan_widget = _bar_strip(parent, place, PlanUI.make(ui.game, Main.UITheme.upright), PlanUI, text)

# Your own schemes while you play as a boss (src/ui/scheme_ui.gd), in the same place: a press opens the four of them.
func _scheme_strip(parent, place: int):
	ui.plan_widget = _bar_strip(parent, place, SchemeUI.make(ui.game, ui.ME, Main.UITheme.upright), PlanUI, SchemeUI.words(ui.game, ui.ME))
	ui.plan_widget.remove_meta("tap_tip")   # (a tap opens the panel, which says it all)
	ui.plan_widget.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ui.plan_widget.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: open_schemes())

func open_schemes():
	close_ultimate_card()
	ult_card = SchemeUI.Board.new()
	ui.screen_root.add_child(ult_card)
	ult_card.setup(ui, _announce, close_ultimate_card)

func _announce(id):
	close_ultimate_card()
	ui._do({"type": "scheme", "player": ui.ME, "id": id})

# Your comeback goal (src/ui/tide_ui.gd) in the same place: it never comes beside a mission or a plan (turn_tide.gd), so
# whatever keeps clear of a plan's strip keeps clear of this one.
func _tide_strip(parent, place: int):
	ui.plan_widget = _bar_strip(parent, place, TideUI.make(ui.game, Main.UITheme.upright), TideUI, TideUI.words(ui.game))

func _bar_strip(parent, place: int, strip, kind, text: String) -> Control:
	var upright = Main.UITheme.upright
	parent.add_child(strip)
	parent.move_child(strip, place)
	if upright:
		strip.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
		strip.offset_top = -kind.TALL / 2.0
		strip.offset_bottom = kind.TALL / 2.0
	else:
		var need = 8.0
		for c in parent.get_children():
			if c != strip and c.name != "BarRest":
				need += c.get_combined_minimum_size().x + 8.0
		for c in parent.get_node("BarRest").get_child(0).get_children():
			if c is Button:
				need += c.get_combined_minimum_size().x + 8.0
		strip.custom_minimum_size = Vector2(clampf(ui._content_w() - need - 8.0, kind.BAR_LEAST, kind.BAR.x), kind.BAR.y)
		strip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	strip.tooltip_text = text
	strip.mouse_entered.connect(ui._on_inspect.bind(text))
	strip.set_meta("tap_tip", true)
	strip.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: ui._on_inspect(text))
	return strip

# UI pass 19: on a narrow bar (an upright phone) the info chips ran past the clipped box and showed cut off ("ENEMY"
# of "ENEMY EFFECT: ..."). When they don't fit, several fold into "BATTLE INFO", and when that is still too wide the
# chip says only "INFO"; a tap or hover lists every text. Chips that act (Signature Move, Surge) never fold.
const FOE_PLATE_LEAST = 190.0
const INFO_CHIPS = ["RulesPill", "GoalChip", "EffectChip", "IntentChip", "NightChip", "TrialChip", "RiskChip", "PortentChip", "BattlefieldChip", "MonsterChip", "GoldenChip", "DinChip", "SnareChip", "AlarmChip"]
func _fold_info_chips(bar, rest_box, rest):
	var info = []
	var need = 0.0
	for c in rest.get_children():
		if c is Button:
			need += c.get_combined_minimum_size().x + 8.0
			if INFO_CHIPS.has(str(c.name)):
				info.append(c)
	if info.is_empty():
		return
	var others = 0.0
	for c in bar.get_children():
		if c != rest_box:
			others += c.get_combined_minimum_size().x + 8.0
	var room = ui._content_w() - others - 8.0
	if ui.game.players[ui.FOE].has("giant") and not Main.UITheme.upright:   # its parts' plates stand in the bar's middle (giant_ui.gd)
		var after = 0.0
		for c in bar.get_children():
			if c.get_index() > rest_box.get_index():
				after += c.get_combined_minimum_size().x + 8.0
		var plates_end = Main.LEFT_W + ui.left_extra + 10.0 + (_table_w() + GiantUI.row_width(ui.game.players[ui.FOE]["giant"]["parts"].size())) / 2.0
		room = min(room, ui._content_w() - after - plates_end - 16.0)
	var plate = bar.get_node_or_null("SidePlate%d" % ui.FOE)
	if need > room and plate != null and plate.custom_minimum_size.x > FOE_PLATE_LEAST:
		var give = min(need - room, plate.custom_minimum_size.x - FOE_PLATE_LEAST)   # the enemy's plate gives room first
		plate.custom_minimum_size.x -= give
		room += give
	if need <= room:
		return
	var keep = need
	for c in info:
		keep -= c.get_combined_minimum_size().x + 8.0
	var chip
	if info.size() == 1:
		chip = info[0]
	else:
		chip = _joined_chip(rest, info, "InfoChips", "BATTLE INFO")
	var natural = chip.get_combined_minimum_size().x
	if natural <= room - keep - 8.0:
		return   # the folded chip fits as it is
	chip.text = "RULES" if str(chip.name) == "RulesPill" else "INFO"   # too narrow for more words: a short tap target

# Din (Wenna): once the Wyrm has stirred, the shared meter shows in the top bar; red when one more card could wake it.
func _din_chip(bar) -> Variant:
	if ui.game == null or ui.game.din < 0:
		return null
	var chip = Button.new()
	chip.text = "DIN %d / %d" % [ui.game.din, ui.game.DIN_WAKE]
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if ui.game.din >= ui.game.DIN_WAKE - 6 else Color(0.6, 0.85, 1.0))
	var text = "Din\nEvery card played adds its cost to the Din (Hushed cards add none, Clamour adds more). When it reaches %d the Wyrm wakes: 6 damage to the Nexus of whoever played the card, and their two strongest units are Stunned." % ui.game.DIN_WAKE
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	chip.name = "DinChip"
	bar.add_child(chip)
	return chip

# Seasons (Almer): the Wheel's current season, once it has started.
func _season_chip(bar) -> Variant:
	if ui.game == null or ui.game.season < 0:
		return null
	var chip = Button.new()
	chip.text = ui.game.SEASONS[ui.game.season].to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", [Color(0.6, 1.0, 0.6), Color(1.0, 0.85, 0.4), Color(1.0, 0.6, 0.3), Color(0.7, 0.9, 1.0)][ui.game.season])
	chip.tooltip_text = "The Wheel of seasons turns one step at each Round Start: Spring, Summer, Autumn, Winter."
	chip.name = "SeasonChip"
	bar.add_child(chip)
	return chip

# Cadence (Kesh): last round's song, so you can see which card type is On the Beat next.
func _song_chip(bar) -> Variant:
	if ui.game == null or not _deck_has_cadence():   # any deck lands a beat by chance: only Cadence decks show it
		return null
	var last = ui.game.players[ui.ME].get("song_last", [])
	var i = ui.game.players[ui.ME].get("song", []).size()
	if i >= last.size():
		return null
	var chip = Button.new()
	chip.text = "NEXT BEAT: " + str(last[i]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
	chip.tooltip_text = "Cadence: a card of this type is On the Beat (it matches the card you played in this place last round)."
	chip.name = "SongChip"
	bar.add_child(chip)
	return chip

func _deck_has_cadence():
	var ids = ui.game.players[ui.ME]["hand"] + ui.game.players[ui.ME]["deck"]
	for u in ui.game.players[ui.ME]["board"]:
		ids.append(u.get("card", ""))
	for id in ids:
		if ui.game.db.cards.has(id) and str(ui.game.card(id).get("text", "")).contains("On the Beat"):
			return true
	return false

# Your own secret Gambit calls this round (the enemy's stay hidden).
func _gambit_chip(bar) -> Variant:
	if ui.game == null or ui.game.players[ui.ME].get("gambits", []).is_empty():
		return null
	var names = []
	for gb in ui.game.players[ui.ME]["gambits"]:
		names.append(str(ui.game.card(gb["call"])["name"]).replace("Call: ", ""))
	var chip = Button.new()
	chip.text = "GAMBIT: " + ", ".join(PackedStringArray(names)).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Main.UITheme.GOLD)
	chip.tooltip_text = "Your secret calls. Each one that comes true pays at Round End."
	chip.name = "GambitChip"
	bar.add_child(chip)
	return chip

# Your champion's Signature Move (Combat.can_move, Ilyo): a gold chip in the top bar while that champion is on the
# board; press it to use the move (once a round, it costs mana). Greyed out when it can't be used right now.
func _move_chip(bar) -> Variant:
	if ui.game == null or ui.watching:
		return null
	var mv = ui.game.move_of(ui.ME)
	if mv.is_empty():
		return null
	var chip = Button.new()
	chip.name = "MoveChip"
	chip.text = "MOVE: %s (%d)" % [str(mv.get("name", "Signature Move")).to_upper(), int(mv.get("cost", 0))]
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, ui.game.can_move(ui.ME))
	if not ui.game.can_move(ui.ME):   # (a lit chip is gold: its letters stay dark)
		chip.add_theme_color_override("font_color", Main.UITheme.GOLD)
	chip.disabled = not ui.game.can_move(ui.ME)
	var text = "Signature Move: %s (%d mana, once a round)\n%s" % [mv.get("name", ""), int(mv.get("cost", 0)), str(mv.get("text", ""))]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(func(): ui._do({"type": "move", "player": ui.ME}))
	bar.add_child(chip)
	return chip

# Surge (Ivo): while a card in your hand has Surge, a chip in the top bar says whether its extra cost is paid when
# you play it; press it to turn Surge off (keep the mana) or on again. Off adds "surge": false to your play actions.
func _surge_chip(bar) -> Variant:
	if ui.game == null or ui.watching:
		return null
	var any = false
	for id in ui.game.players[ui.ME]["hand"]:
		if ui.game.card(id).has("surge"):
			any = true
			break
	if not any:
		return null
	var chip = Button.new()
	chip.name = "SurgeChip"
	chip.text = "SURGE: OFF" if ui.surge_off else "SURGE: ON"
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, not ui.surge_off)
	if ui.surge_off:   # (a lit chip is gold: its letters stay dark)
		chip.add_theme_color_override("font_color", Main.UITheme.FAINT)
	var text = ("Surge is off: your Surge cards are played without their extra cost, and without their Surge bonus. Press to turn it on."
		if ui.surge_off else "Surge is on: your Surge cards pay their extra cost for their bonus whenever you have the mana. Press to turn it off.")
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(func():
		ui.surge_off = not ui.surge_off
		_refresh())
	bar.add_child(chip)
	return chip

# Snares (Brea): the Snares each side has set, as a chip in the top bar. Yours are named on hover or tap; the
# enemy's only show how many there are (which ones stay hidden until they spring).
func _snare_chip(bar) -> Variant:
	if ui.game == null:
		return null
	var mine = ui.game.players[ui.ME].get("snares", [])
	var theirs = ui.game.players[ui.FOE].get("snares", [])
	if mine.is_empty() and theirs.is_empty():
		return null
	var parts = []
	if not mine.is_empty():
		parts.append("YOUR SNARES %d" % mine.size())
	if not theirs.is_empty():
		parts.append("ENEMY SNARES %d" % theirs.size())
	var chip = Button.new()
	chip.name = "SnareChip"
	chip.text = " / ".join(PackedStringArray(parts))
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(0.62, 0.85, 0.5))
	var lines = []
	for id in mine:
		lines.append("%s: %s" % [ui.game.card(id).get("name", ""), str(ui.game.card(id).get("text", "")).replace("Snare: ", "")])
	var text = "Snares are set face down and spring by themselves."
	if not lines.is_empty():
		text += "\nYour Snares:\n" + "\n".join(PackedStringArray(lines))
	if not theirs.is_empty():
		text += "\nThe enemy has %d hidden Snare%s." % [theirs.size(), "" if theirs.size() == 1 else "s"]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	bar.add_child(chip)
	return chip

# A gold bar down the outer side of an edge card and an EDGE tag at its top corner (Edgeplay hint).
func _edge_mark(size, left) -> Control:
	var box = Control.new()
	box.name = "EdgeMark"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size = size
	var bar = ColorRect.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.color = Color(Main.UITheme.GOLD, 0.85)
	bar.size = Vector2(4, size.y - 16)
	bar.position = Vector2(-3 if left else size.x - 1, 8)
	box.add_child(bar)
	var tag = Label.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.text = "EDGE"
	tag.add_theme_font_size_override("font_size", 11)
	tag.add_theme_color_override("font_color", Main.UITheme.GOLD)
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	tag.add_theme_constant_override("outline_size", 4)
	tag.position = Vector2(4 if left else size.x - 34, -16)
	box.add_child(tag)
	return box

# Edgeplay (Dace): true when a card of yours in hand or on the board cares which hand cards sit at the edges.
func _edgeplay_matters() -> bool:
	if ui.game == null:
		return false
	var ids = ui.game.players[ui.ME]["hand"].duplicate()
	for u in ui.game.players[ui.ME]["board"]:
		ids.append(u.get("card", ""))
	for id in ids:
		var cd = ui.game.card(id)
		for kw in cd.get("keywords", []):
			if str(kw).ends_with("edgeplay"):
				return true
		if JSON.stringify(cd.get("abilities", [])).contains("played_from_edge"):
			return true
	return false

# Enemy intent (src/ui/enemy_intent.gd): what the enemy's powers do at this Round End, at the next Round Start and
# when its Nexus falls to half, as an amber chip in the top bar; hover or tap lists them all.
func _intent_chip(bar) -> Variant:
	if ui.game == null or ui.watching or not ui.ai_enabled or not PlanUI.EnemyPlans.coming(ui.game).is_empty():
		return null
	var s = Main.EnemyIntent.summary(ui.game, ui.FOE)
	if s.is_empty():
		return null
	var chip = Button.new()
	chip.name = "IntentChip"
	chip.text = "\u26a0 " + Main.EnemyIntent.chip_text(s)
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color(1.0, 0.72, 0.35))
	var text = "Enemy intent\n" + Main.EnemyIntent.describe(s)
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	var first = s.get("round_end", s.get("next_round", []))
	if not first.is_empty():
		chip.set_meta("ref_source", first[0]["id"])   # the cards and keywords it names beside it (ref_peek.gd)
	bar.add_child(chip)
	return chip

# The enemy effect of this adventure stop, as a chip in the top bar; hover shows what it does.
# The battle trial you took for this stop: an amber chip with the gold it pays on a win.
func _trial_chip(bar) -> Variant:
	var src = ui.db.ability_source(ui.battle_trial) if ui.battle_trial != "" and ui.run != null else null
	if src == null:
		return null
	var chip = Button.new()
	chip.name = "TrialChip"
	chip.text = "TRIAL: " + str(src["name"]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color("#ffb85a"))
	var gold = int(ui.run.state.get("trial", {}).get("gold", 0))
	var text = "Battle trial: %s\n%s\nWin this battle for %d extra gold." % [src["name"], str(src["text"]), gold]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	chip.set_meta("ref_source", ui.battle_trial)
	bar.add_child(chip)
	return chip

# A battle for a reward at stake (src/adventure/risk_it.gd).
func _risk_chip(bar) -> Variant:
	if ui.run == null or not RiskUI.RiskIt.fighting(ui.run):
		return null
	var chip = Button.new()
	chip.name = "RiskChip"
	chip.text = "DOUBLE OR NOTHING"
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", RiskUI.RiskIt.COLOR)
	var text = RiskUI.chip_text(ui.run)
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	bar.add_child(chip)
	return chip

# A battle at night (src/adventure/day_night.gd): the effect the dark gives the enemy.
func _night_chip(bar) -> Variant:
	if ui.battle_night == "":
		return null
	var src = ui.db.ability_source(ui.battle_night)
	var chip = Button.new()
	chip.name = "NightChip"
	chip.text = "NIGHT" + (": " + str(src["name"]).to_upper() if src != null else "")
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", NIGHT_COLOUR)
	var text = "Night battle%s\nThe enemy has more Nexus health in the dark. Win for more gold and one more reward to choose from." % (
		": %s\n%s" % [src["name"], str(src["text"]).trim_prefix("Enemy effect. ")] if src != null else "")
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	if src != null:
		chip.set_meta("ref_source", ui.battle_night)
	bar.add_child(chip)
	return chip

# This battle's portent (src/adventure/portents.gd): a blue chip; both sides play under it.
func _portent_chip(bar) -> Variant:
	var src = ui.db.ability_source(ui.battle_portent) if ui.battle_portent != "" else null
	if src == null:
		return null
	var chip = Button.new()
	chip.name = "PortentChip"
	chip.text = "PORTENT: " + str(src["name"]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", PORTENT_COLOUR)
	var text = "Portent: %s\n%s\nYou and the enemy both play under it this battle." % [src["name"], str(src["text"]).trim_prefix("Portent. ")]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	chip.set_meta("ref_source", ui.battle_portent)
	bar.add_child(chip)
	return chip

# A living battlefield (src/engine/battlefield.gd): its name, how its ground moves and what every ground does.
func _battlefield_chip(bar) -> Variant:
	if ui.game == null or ui.game.field.is_empty():
		return null
	var chip = Button.new()
	chip.name = "BattlefieldChip"
	chip.text = "GROUND: " + str(ui.game.field["name"]).to_upper()
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", GROUND_COLOUR)
	var lines = ["Living battlefield: %s" % ui.game.field["name"], str(ui.game.field["text"])]
	for kind in Battlefield.kinds_of(ui.game.field["rows"]):
		lines.append("%s: %s" % [Battlefield.NAMES[kind], Battlefield.TEXTS[kind]])
	lines.append("Only units in a fight feel it. Drag an attacker to the lane you want, two to a lane.")
	var text = "\n".join(PackedStringArray(lines))
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	bar.add_child(chip)
	return chip

# A wild monster (src/engine/monster.gd): when it comes, how it stands, and in the end who has its power.
func _monster_chip(bar) -> Variant:
	if ui.game == null or ui.game.monster.is_empty() or (MonsterUI.shows(ui) and str(ui.game.monster["state"]) != "slain"):
		return null   # (its own plate on the table says when it comes and how it stands)
	var m = ui.game.monster
	var chip = Button.new()
	chip.name = "MonsterChip"
	var power = str(ui.db.powers.get(m["power"], {}).get("name", "")).to_upper()
	match str(m["state"]):
		"coming", "here":
			chip.text = "MONSTER"
		_:
			chip.text = "%s: %s" % ["YOU TOOK" if m["by"] == ui.ME else "ENEMY TOOK", power]
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", MonsterUI.COLOUR if m["by"] != ui.FOE else MonsterUI.FOE_HUNT)
	var text = MonsterUI.Kit.words(ui) if m["state"] != "slain" else "%s fell. %s its power for the rest of this battle: %s" % [m["name"],
		"You have" if m["by"] == ui.ME else "The enemy has", MonsterUI.Kit.power_text(ui.db, m["power"])]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	bar.add_child(chip)
	return chip

# A golden foe (src/adventure/gilded.gd, Combat flee_round): a gold chip counting the rounds until it flees.
func _golden_chip(bar) -> Variant:
	if ui.game == null or int(ui.game.flee_round) <= 0:
		return null
	var chip = Button.new()
	chip.name = "GoldenChip"
	chip.text = "GOLDEN FOE: LAST ROUND" if int(ui.game.round_num) >= int(ui.game.flee_round) else "GOLDEN FOE"   # (the round's own label counts: "ROUND 2 OF 3")
	chip.focus_mode = Control.FOCUS_NONE
	Main.UITheme.chip(chip, false)
	chip.add_theme_color_override("font_color", Color("#ffd264"))
	var text = "Golden foe\nIt flees at the end of Round %d. Destroy its Nexus first for %d gemstones and %d Pet Treats; if it gets away, the battle still counts as won." % [int(ui.game.flee_round), Main.Gilded.GOLDEN_GEMS, Main.Gilded.GOLDEN_TREATS]
	chip.tooltip_text = text
	chip.mouse_entered.connect(ui._on_inspect.bind(text))
	chip.pressed.connect(ui._on_inspect.bind(text))
	chip.set_meta("tap_tip", true)
	bar.add_child(chip)
	return chip

func _log_text():
	var lines = []
	var first = max(0, ui.game.log_lines.size() - 30)
	for i in range(ui.game.log_lines.size() - 1, first - 1, -1):
		lines.append(ui.game.log_lines[i].replace("P0:", "You:").replace("P1:", "Enemy:"))
	return Main.CardView.join_lines(lines)

func _stack_line():
	if ui.game.stack.is_empty():
		return " "
	var names = []
	for item in ui.game.stack:
		var who = "yours" if item["player"] == ui.ME else "enemy"
		var aim = ""
		var u = ui.game.find_unit(item["target"])
		var l = ui.game.find_landmark(item["target"])
		if u != null:
			aim = " on " + ui.game.card(u["card"])["name"]
		elif l != null:
			aim = " on " + ui.game.card(l["card"])["name"]
		names.append("%s (%s)%s" % [ui.db.cards[item["card"]]["name"], who, aim])
	return "Spells waiting: " + Main.CardView.join_lines(names, ", ")

func _defending():
	return ui.game.phase == "block" and ui.game.stack.is_empty() and ui.game.priority == ui.ME and ui.game.attacking_player == ui.FOE

func _prompt():
	if ui.message != "":
		return ui.message
	if ui.watching and not ui.replay_queue.is_empty():
		return "Watching a replay: step %d of %d. Skip jumps to the end." % [ui.game.history.size(), ui.game.history.size() + ui.replay_queue.size()]
	if ui.game.phase == "over":
		if not ui.watching:   # (UX round 3: the result screen says it, with its own buttons)
			return ""
		if ui.game.winner == 2:
			return "DRAW"
		return "VICTORY!" if ui.game.winner == ui.ME else "DEFEAT"
	if ui.game.phase == "mulligan":
		return "Swap any cards you don't want, then press the dial."
	if _my_choice():
		return "Choose one." if ui.game.choices[0]["kind"] == "mode" else "Choose one of the cards."
	if ui.game.priority != ui.ME:
		return "Waiting for the enemy."
	if ui.selected_hand != -1:
		var chosen = ui.game.card(ui.game.players[ui.ME]["hand"][ui.selected_hand])
		var picks = ui.game.target_specs(chosen).size()
		if picks > 1:
			return "Choose target %d of %d (blue border) for %s." % [ui.picked_targets.size() + 1, picks, chosen["name"]]
		return "Choose a target (blue border) for %s." % chosen["name"]
	if _defending():
		if ui.preview.get("fatal", false):
			return "This attack defeats you unless you stop more of it: block, or answer with a spell."
		return "Enemy attack! Drag a unit up across from an attacker to block it, or tap your unit, then the attacker."
	if not ui.game.stack.is_empty():
		return "A spell is waiting. Respond with a green card, or let it resolve."
	if ui.game.phase == "combat_response":
		if ui.game.attacking_player != ui.ME:
			return "The fight is about to start. Answer with a combat spell, or let it begin."
		return "Blocks are set. Play a combat spell, or start the fight."
	var stand = LastStandUI.prompt(ui.game, ui.ME)
	if stand != "":
		return stand
	var tip = GiantUI.hint(ui) + MonsterUI.hint(ui)   # (a battle has one of them at most)
	if tip != "":
		return tip
	var plan = ui._board_part().plan
	if not ui.attack_group.is_empty() and plan.can_pair():
		return "Drag a glowing enemy onto your unit that should fight it, or attack now."
	if ui.game.can_attack(ui.ME):
		if plan.row_units(false).size() > 1 and ui.attack_group.is_empty():
			return "Your turn: drag units up to attack (swipe up on the empty table to send them all), play a card, or pass."
		return "Your turn: drag units up to attack, play a green card, or pass."
	return "Your turn: play a green card, or pass."

func _pass_text():
	if not ui.game.stack.is_empty():
		return "Resolve"
	if ui.game.phase == "combat_response":
		return "Fight!"
	if ui.game.phase == "block":
		return "OK"
	return "End round" if ui.game.passes >= 1 else "Pass"

# The main action shown on the round ring: [caption, callback or null, highlighted].
func _primary():
	if ui.watching:
		if ui.game.phase == "over" or ui.replay_queue.is_empty():
			return ["HISTORY", ui.show_history, true]
		return ["WATCHING", null, false]
	if ui.game.phase == "over":
		if ui.run != null:
			return ["CONTINUE" if ui.game.winner == ui.ME or RiskUI.RiskIt.fighting(ui.run) else "RESULTS", ui._on_battle_done, true]
		if ui.battle_config.get("source", "") == "tournament":
			return ["BRACKET", ui.show_tournament, true]
		if ui.battle_config.has("puzzle"):
			var next = ui.next_puzzle()
			if ui.game.winner == ui.ME and next != "":
				return ["NEXT PUZZLE", ui.start_puzzle.bind(next), true]
			return ["TRY AGAIN", ui.start_puzzle.bind(ui.battle_config["puzzle"]), ui.game.winner != ui.ME]
		return ["AGAIN", ui.start_config.bind(ui.battle_config), false]
	if ui.game.phase == "mulligan":
		return ["READY" if ui.mulligan_pick.is_empty() else "SWAP %d" % ui.mulligan_pick.size(), ui._on_confirm_mulligan, true]
	if _my_choice():
		return ["CHOOSE", null, false]
	if ui.game.priority != ui.ME:
		return ["ENEMY TURN", null, false]
	if ui.selected_hand != -1:
		return ["CANCEL", ui._on_clear, false]
	if _defending():
		return ["NO BLOCK" if ui.blocks.is_empty() else "BLOCK %d" % ui.blocks.size(), ui._on_confirm_blocks, not ui.blocks.is_empty()]
	if not ui.attack_group.is_empty() and ui.game.can_attack(ui.ME):
		return ["ATTACK %d" % ui.attack_group.size(), ui._on_attack, true]
	return [_pass_text().to_upper(), ui._on_pass, false]

func note_feat(text, sub = ""):
	if ui.end_feats_for != ui.battle_serial:
		ui.end_feats = []
		ui.end_feats_for = ui.battle_serial
	for f in ui.end_feats:
		if f["text"] == text:
			return
	ui.end_feats.append({"text": text, "sub": sub})

# The words over VICTORY or DEFEAT: who you fought.
func _result_over(result) -> String:
	var who = str(ui.battle_name).strip_edges()
	if who == "" or result.has("fled"):
		return who
	return "Against " + who

# The paintings on the result screen: your champion as it stood at the end, and a run's second champion.
func _result_art() -> Array:
	var out = [hero_art(ui.ME)]
	var second = str(ui.run.state.get("second_champion", "")) if ui.run != null else ""
	if ui.db.champions.has(second):
		out.append(ui.db.art_file(str(ui.db.champions[second]["card"])))
	return out.filter(func(f): return f != "")

# The result screen's buttons, [caption, callback, primary]: the ring's action, then Back to studio / Main menu.
func result_actions() -> Array:
	var out = []
	var main_action = _primary()
	if main_action[1] != null:
		out.append([main_action[0], main_action[1], true])
	if Main.InstantReplay.offered(ui):
		out.append(["WATCH AGAIN", ui.watch_moment, false])
	if ui.watching or ui.run == null:
		if not ui.watching and ui.studio != null and (ui.battle_name.begins_with("Playtest") or ui.encounter_id.begins_with("custom:")):
			out.append(["BACK TO STUDIO", ui.show_studio, false])
		if not ui.watching and ui.battle_config.has("puzzle"):
			if ui.game.winner == ui.ME:
				out.append(["TRY AGAIN", ui.start_puzzle.bind(ui.battle_config["puzzle"]), false])
			out.append(["PUZZLES", ui.show_puzzles, false])
		out.append(["MAIN MENU", ui.show_menu, false])
	return out

# Secondary actions under the ring.
func _build_controls(box):
	if ui.watching:
		_bar_button(box, "Main menu", ui.show_menu)
		return
	if ui.game.phase == "over":
		return   # (UX round 3: the result screen's own buttons; under the ring they said the same thing again)
	if ui.game.phase == "mulligan" or ui.game.priority != ui.ME or ui.selected_hand != -1 or _my_choice():
		return
	if not ui.blocks.is_empty() or not ui.attack_group.is_empty():
		_bar_button(box, "Clear", ui._on_clear)
	if not _defending() and ui.game.can_attack(ui.ME) and not ui.attack_group.is_empty():
		_bar_button(box, "Pass instead", _on_clear_and_pass)

func _on_clear_and_pass():
	ui.attack_group = {}
	ui.attack_lanes = {}
	ui.selected_unit = -1
	ui._on_pass()

func _show_intro(info):
	var v = Main.VsIntro.new()
	v.size = ui.size   # setup lays the halves out for this size, before the node has anchors
	v.setup(ui, info, ui.game.first_attacker if ui.game != null else 0)
	ui.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.play()
	var kind = str(info.get("sides", [{}, {}])[1].get("kind", "")) if info.get("sides", []).size() > 1 else ""
	if kind in ["rival", "echo"]:   # their duel is an elite's fight (src/adventure/road_rival.gd), and so is an Echo's
		kind = "elite"
	if kind in ["boss", "elite"] and ui.effects_level() == "full":
		var half = v.get_global_rect()
		Main.BattleFx.Painted.play(v, kind + "_entrance", half.position + Vector2(half.size.x * 0.75, half.size.y * 0.5), 0.45, {"seed": 9})
	ui.intro_node = v

func _hover_shot():
	ui.ai_token += 1
	ui.ai_enabled = false
	_refresh()
	for i in range(3):
		await ui.get_tree().process_frame
	for w in _all_card_widgets(ui.screen_root):
		if w.info.get("id", "") == "astra_torment:torment_king":
			_show_inspect(Main.CardView.unit_details(ui.game, ui.game.players[ui.FOE]["board"][0]), w, w.info)
			break

func _all_card_widgets(node):
	var out = []
	for c in node.get_children():
		if c.is_queued_for_deletion():
			continue
		if c is Main.CardWidget:
			out.append(c)
		out.append_array(_all_card_widgets(c))
	return out

# One keyword explained: its name in gold above its rules text.
func _keyword_box(kw):
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", Main.UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.96), Main.UITheme.LINE_BRIGHT, Color(0, 0, 0, 0.5), 1, 8, 8))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var tex = Main.CardWidget.texture(Main.ArtFolder.keyword_icon(kw.get("id", "")))
	if tex != null:
		var icon = TextureRect.new()
		icon.name = "KeywordIcon"
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(26, 26)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(icon)
	var name = ui._add_label(head, ("" if tex != null else "\u25C6  ") + str(kw.get("name", "")).to_upper(), 13)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Main.UITheme.heading(name, 13, Main.UITheme.GOLD, 2, 700)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = ui._add_label(v, str(kw.get("text", "")), 12, Main.UITheme.TEXT)
	t.custom_minimum_size.x = 256
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

# An item's box for the hover panel and the full card view: its round picture, its name in its rarity's colour (with
# "x2" when the card holds it twice), "Rare item" and its text. e is an ItemIcons.group entry.
func _item_box(e):
	var it = ui.db.items.get(str(e.get("id", "")), {})
	var box = PanelContainer.new()
	box.name = "ItemBox_" + str(e.get("id", "")).validate_node_name()
	var col = Main.ItemIcons.rarity_colour(e.get("rarity", it.get("rarity", "common")))
	box.add_theme_stylebox_override("panel", Main.UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.96), Color(col, 0.75), Color(0, 0, 0, 0.5), 1, 8, 8))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(v)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var pip = Main.ItemIcons.row([{"id": str(e.get("id", "")), "rarity": e.get("rarity", "common")}], {}, 30.0)
	pip.name = "ItemIcon"
	head.add_child(pip)
	var names = VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(names)
	var count = int(e.get("count", 1))
	var name = ui._add_label(names, str(e.get("name", it.get("name", ""))).to_upper() + ("" if count < 2 else "  x%d" % count), 13)
	Main.UITheme.heading(name, 13, col.lightened(0.25), 2, 700)
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind = ui._add_label(names, "%s item" % str(e.get("rarity", it.get("rarity", "common"))).capitalize() if str(it.get("archetype", "")) != "fused" else "Card fusion", 10, Main.UITheme.DIM)
	kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = ui._add_label(v, str(it.get("text", "")), 12, Main.UITheme.TEXT)
	t.custom_minimum_size.x = 256
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

func _hide_inspect():
	if is_instance_valid(ui.inspect_panel):
		ui.inspect_panel.visible = false

func _float_number(parent, text, color):
	if ui.effects_level() == "off":
		return
	var f = Main.HudWidgets.floating(text, color)
	f.position = Vector2(parent.custom_minimum_size.x / 2 - 14, 0)
	parent.add_child(f)

# Animations for what changed since the last render (see battle_fx.gd).
func _plan_fx(old_rects, stale = null):
	if not is_same(ui.fx_game, ui.game):
		ui.fx_game = ui.game   # a new or rebuilt battle (undo, replay, restart): nothing to animate yet
		ui.fx_seen = ui.game.fx.size()
		ui.fx_before = {}
		if ui.sound != null:
			ui.sound.warm(ui._battle_stings())
		if ui.is_inside_tree():
			Main.BattleFx.Painted.warm()   # the first blows' pictures, off the main thread
	var events = ui.game.fx.slice(ui.fx_seen)
	ui.fx_seen = ui.game.fx.size()
	events = Main.BattleFx.Signature.mark(events, func(id): return Main.BattleFx.Signature.way_of(ui.db, Main.CardDB.base_of(id)), ui.battle_serial)
	var after = Main.BattleFx.snapshot(ui.game)
	ui.last_fx_plan = Main.BattleFx.BossFall.steps(Main.BattleFx.plan(ui.fx_before, after, events, ui.effects_level()), after, _boss_falling())
	if not ui.watching:
		Main.InstantReplay.note(ui, ui.last_fx_plan)
	# a redraw with nothing new to animate (a selection, a hover) keeps the wait of the animations before it, so the
	# enemy's next move never comes early (it did: fx_end_ms went to 0 on every such redraw)
	if not ui.last_fx_plan.is_empty():
		var sp = clamp(Main.BattleFx.speed, 0.25, 8.0)
		ui.fx_end_ms = Time.get_ticks_msec() + int(Main.BattleFx.duration(ui.last_fx_plan) / sp * 1000.0)
		ui.fx_core_end_ms = Time.get_ticks_msec() + int(Main.BattleFx.core_duration(ui.last_fx_plan) / sp * 1000.0)
		Main.BattleFx.lost_ms = 0.0
		if ui.is_inside_tree() and ui.effects_level() != "off":
			Main.BattleFx.absorb_hitch(ui.get_tree())
	if ui.last_fx_plan.is_empty() or not ui.is_inside_tree():
		_redraw_sounds_now()
		ui._landing_accent_now()
		if stale != null:
			_drop_stale(stale)
		ui.screen_root.modulate.a = 1.0
		if ui.is_inside_tree():
			_restore_hover.call_deferred()
		return
	_duck_for_phase(ui.last_fx_plan)
	var lands = {}
	for uid in ui.target_widgets:
		if not ui.unit_widgets.has(uid):
			lands[uid] = ui.target_widgets[uid]
	# landmarks that weren't on the board before this redraw land like a summoned unit (BattleFx._land_new_landmarks)
	var new_lands = {}
	for p in range(2):
		for l in ui.game.players[p]["landmarks"]:
			if lands.has(l["uid"]) and not ui._land_rects.has(l["uid"]):
				new_lands[l["uid"]] = {"w": lands[l["uid"]], "side": p, "card": str(l["card"]),
					"weight": Main.CardWeight.tier(int(ui.db.cards.get(Main.CardDB.base_of(str(l["card"])), {}).get("cost", 0)))}
	var more = {"hand": ui.hand_widgets.duplicate(), "mana": ui.mana_widgets.duplicate(), "token": ui.token_widgets.duplicate(), "deck_nodes": ui.deck_piles.duplicate(),
		"sfx": ui.sfx, "keyword": _fx_keyword, "banner": ui.result_banner, "flawless_reward": _flawless_text(),
		"lands": lands, "land_rects": ui._land_rects.duplicate(), "mulligan_out": ui._mulligan_out.duplicate(), "mulligan_keep": ui._mulligan_keep.duplicate(), "foe_hand_node": ui.enemy_hand_strip,
		"ult": ui.ult_widgets.duplicate(), "mates": mates.duplicate(), "team": _team_fx(), "heroes": ui.hero_widgets.duplicate(), "worn": range(2).map(func(s): return Main.BattleFx.Portraits.wear_of(ui.fx_before.get("nexus", [0, 0])[s], ui.game.players[s].get("max_nexus", 1))), "guards": ui.guard_widgets.duplicate(), "ground": ui.ground_view, "giants": [{}, {}] if ui.ME != 0 or ui.giant_widgets.is_empty() else [{}, ui.giant_widgets.duplicate()], "monster": ui.monster_widget, "monster_region": _region_of_card(str(ui.game.monster.get("card", ""))), "mission": ui.mission_widget, "plan": ui.plan_widget, "mission_words": ui.game.mission, "ult_faces": [hero_art(ui.ME), hero_art(ui.FOE)], "leads": [ui.db.champion_root(hero_face(ui.ME)), ui.db.champion_root(hero_face(ui.FOE))], "boss_region": _boss_land(), "table": ui.table_node, "redraw_sounds": ui.redraw_sounds.duplicate(), "stack": ui.stack_view, "new_lands": new_lands}
	# what a card sounds like as it lands (land_sounds.gd)
	var falls = Main.BattleFx.landings(ui.last_fx_plan, new_lands)
	if Main.Sound.LandSounds.mark(falls, _region_of_card, _weight_of_card, ui.landing_accent):
		ui.landing_accent = {}
	ui._landing_accent_now()
	more["landings"] = falls
	if ui.sound != null:
		ui.sound.warm(ui._landing_sounds())
	if not new_lands.is_empty():
		var land_end = Main.BattleFx.landmarks_end(ui.last_fx_plan, new_lands)
		ui.fx_end_ms = max(ui.fx_end_ms, Time.get_ticks_msec() + int(land_end / clamp(Main.BattleFx.speed, 0.25, 8.0) * 1000.0))
	ui.redraw_sounds = []
	ui._mulligan_out = []
	ui._mulligan_keep = []
	Main.BattleFx.hold(ui.last_fx_plan, ui.unit_widgets, ui.nexus_widgets, more)
	MissionUI.hold(ui.mission_widget, ui.last_fx_plan)
	var layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 15
	layer.set_meta("fx_layer", true)
	ui.screen_root.add_child(layer)
	ui.fx_layer = layer
	_run_fx.call_deferred(ui.last_fx_plan, layer, ui.unit_widgets.duplicate(), old_rects, ui.nexus_widgets.duplicate(), ui.play_origin, stale, more)
	ui.play_origin = {}

# The boss that ends the road, once this battle is won: it gets an ending of its own (drama/boss_fall.gd). {} for every
# other battle and while a replay is watched.
func _boss_falling() -> Dictionary:
	if ui.watching or ui.run == null or ui.game.phase != "over" or ui.game.winner != ui.ME or ui.run.state.get("status", "") != "combat":
		return {}
	return {"name": ui.battle_name, "side": ui.FOE} if ui.run.is_final_boss(ui.run.current_node()) else {}

# The land whose element a falling boss breaks in: its champion's, else the battle's.
func _boss_land() -> String:
	var own = _region_of_card(hero_face(ui.FOE))
	if not Main.BattleFx.Painted.region_signature(own).is_empty():
		return own
	return Main.BattleFx.Weather.land_named(ui.battle_land())

# A boss crossing into its next phase, or a last stand: the music dips under the slam and swells back (MusicPlayer.duck).
func _duck_for_phase(plan):
	if ui.music == null:
		return
	for st in plan:
		if str(st.get("anim", "")) in ["phase", "last_stand", "boss_fall"]:
			var at = float(st.get("at", 0.0)) / clamp(Main.BattleFx.speed, 0.25, 8.0)
			if st["anim"] == "boss_fall":   # the victory's music comes in as it breaks
				var broken = Main.BattleFx.BossFall.broken_at(plan) / clamp(Main.BattleFx.speed, 0.25, 8.0)
				ui.fall_until = Time.get_ticks_msec() + int(broken * 1000.0)
				ui.get_tree().create_timer(broken + 0.05).timeout.connect(ui._queue_music)
			if at <= 0.0:
				ui.music.duck()
			else:
				ui.get_tree().create_timer(at).timeout.connect(ui.music.duck)
			return

# The redraw's sounds with nothing animated to wait for: they play at once.
func _redraw_sounds_now():
	if ui.sound != null:
		for name in ui.redraw_sounds:
			ui.sound.play(name)
	ui.redraw_sounds = []

func _weight_of_card(id) -> int:
	var c = ui.game.card(id) if ui.game != null else {}
	return Main.CardWeight.tier(int(c.get("cost", 0)), c.get("champion", false))

func _region_of_card(id) -> String:
	if ui.game == null or str(id) == "":
		return ""
	var cards = ui.game.db.cards
	var c = cards.get(str(id), cards.get(ui.db.base_of(str(id)), {}))
	var r = str(c.get("region", "")) if typeof(c) == TYPE_DICTIONARY else ""
	return r if r != "" else str(ui.card_region(id))   # a champion's own cards print none: theirs is the champion's

# The old page goes once the new one is laid out. Effects still showing on its layer (a stat number, a burst, a
# banner) used to vanish with it at full strength; they now fade out over the new page instead, where they were.
const FX_FADE = 0.15

# The weather goes over to the page that shows (drama/weather.gd).
func _weather():
	if ui.is_inside_tree() and ui.game != null and ui.effects_level() != "off":
		Main.BattleFx.Weather.follow(ui.table_node, ui.battle_serial, ui.battle_land(), Main.BattleFx.Weather.stage(ui.game))

func _drop_stale(stale):
	_weather()
	if not is_instance_valid(stale):
		return
	if ui.is_inside_tree() and ui.effects_level() != "off":
		for c in stale.get_children():
			if c is Control and c.has_meta("fx_layer") and c.get_child_count() > 0:
				c.reparent(ui, true)
				ui.move_child(c, ui.screen_root.get_index() + 1)
				c.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var t = c.create_tween()
				t.tween_property(c, "modulate:a", 0.0, FX_FADE / clamp(Main.BattleFx.speed, 0.25, 8.0))
				t.tween_callback(c.queue_free)
	stale.queue_free()

func _run_fx(steps, layer, widgets, old_rects, orbs, origin = {}, stale = null, more = {}):
	if not is_instance_valid(layer):
		if is_instance_valid(stale):
			_drop_stale(stale)
		ui.screen_root.modulate.a = 1.0
		return
	await ui.get_tree().process_frame   # let the new screen lay out first
	if is_instance_valid(stale):
		_drop_stale(stale)
	ui.screen_root.modulate.a = 1.0
	_restore_hover()
	if is_instance_valid(layer):
		# spells show in the middle of the table, between the two rows of units
		var center = Vector2.ZERO
		if is_instance_valid(ui.board_rows[0]) and is_instance_valid(ui.board_rows[1]):
			center = (ui.board_rows[0].get_global_rect().get_center() + ui.board_rows[1].get_global_rect().get_center()) / 2.0
		var decks = []
		for n in more.get("deck_nodes", []):
			decks.append(n.get_global_rect() if is_instance_valid(n) else Rect2())
		more["deck"] = decks
		var strip = more.get("foe_hand_node")
		more["foe_hand"] = strip.get_global_rect() if is_instance_valid(strip) else Rect2()
		more["region_of"] = func(id): return _region_of_card(id)
		more["root_of"] = func(id): return ui.db.champion_root(id)
		ui._fx_sides = {}
		for st in steps:
			if st.get("anim", "") == "death" and st.has("card"):
				ui._fx_sides[st["card"]] = st.get("side", ui.ME)
		Main.BattleFx.play(steps, layer, widgets, old_rects, orbs, _fx_card, center, origin, more)
		var lands = {}
		if ui.game != null:
			for p in range(2):
				for uid in ui.game.landmark_ids(p):
					if ui.target_widgets.has(uid):
						lands[uid] = ui.target_widgets[uid]
		Main.BattleFx.slide_landmarks(lands, more.get("land_rects", {}), steps)

# The screen is rebuilt after each move, so the hand card under the pointer is lifted again straight away
# instead of waiting for the pointer to move.
func _restore_hover():
	if not ui.is_inside_tree() or ui.screen != "combat" or (is_instance_valid(ui.aim) and ui.aim.dragging):
		return
	var mp = ui.get_global_mouse_position()
	for i in range(ui.hand_widgets.size() - 1, -1, -1):
		var w = ui.hand_widgets[i]
		if is_instance_valid(w) and w.get_global_rect().has_point(mp):
			w._hover(true)
			ui.restored_hover = w
			return

# Drops a lift made by _restore_hover once the pointer leaves the card (Godot never saw it enter).
func check_restored_hover():
	if ui.restored_hover == null:
		return
	if not is_instance_valid(ui.restored_hover):
		ui.restored_hover = null
		return
	if not ui.restored_hover.get_global_rect().has_point(ui.get_global_mouse_position()):
		if not ui.restored_hover.held:
			ui.restored_hover._hover(false)
		ui.restored_hover = null

# A keyword's name and icon for the "keyword gained" pop (battle_juice.gd).
func _fx_keyword(kw) -> Dictionary:
	var id = str(kw)
	var data = ui.db.keywords.get(id, ui.db.keywords.get(id.get_slice(":", 1) if ":" in id else id, {}))
	return {"name": str(data.get("name", id)), "icon": Main.CardWidget.texture(Main.ArtFolder.keyword_icon(id.get_slice(":", 1) if id.begins_with("base:") else id))}

# Adventure gold for a battle won without your Nexus taking damage (economy "flawless": {"gold"}); 0 outside runs.
func flawless_gold() -> int:
	if ui.run == null:
		return 0
	return max(0, int(ui.progression.economy().get("flawless", {}).get("gold", 0)))

func _flawless_text() -> String:
	var g = flawless_gold()
	return ("+%d gold for a flawless victory" % g) if g > 0 else "Your Nexus took no damage"

func _fx_card(card_id, card_size) -> Variant:
	if ui.game == null or not ui.db.cards.has(card_id):
		return null
	var w = Main.CardWidget.new()
	w.custom_minimum_size = card_size
	w.size = card_size
	var info = ui._card_info(card_id)
	# a unit that has just died or is about to turn is drawn like the board tile it was: small, or wide in the lane.
	# Board tiles are about square or wider, cards in hand are tall (the size may include a hover scale).
	var board = ui.db.cards[card_id]["type"] == "unit" and card_size.y > 0 and card_size.x / card_size.y >= 0.85
	if board:
		info.erase("cost")
		info["level"] = ui.champion_level(card_id)
		ui._tile_info(info, ui._fx_sides.get(card_id, ui.ME), null, card_size.x / card_size.y >= 1.48)   # lane cards are 1.6 wide, back-row tiles about 1.36
	else:
		info["hand_room"] = card_size.x   # a card on its way keeps the keyword row it had in the hand
	w.setup(info, "none", board)
	return w

func _remember_state():
	ui.fx_before = Main.BattleFx.snapshot(ui.game)
	ui.last_stack = ui.game.stack.size()
	ui.last_health = {}
	for p in range(2):
		ui.last_nexus[p] = ui.game.players[p]["nexus"]
		for u in ui.game.players[p]["board"]:
			ui.last_health[u["uid"]] = ui.game.health_of(u)
			ui.seen_units[u["uid"]] = true
