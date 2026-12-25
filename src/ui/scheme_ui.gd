extends RefCounted
# Your schemes while you play as a boss (src/adventure/lairs.gd; the rules are src/engine/enemy_plans.gd, side 0): the
# strip that stands where a boss's plan would, and the panel a press on it opens, with all four, what each would do right
# now, what the hero must do to stop it, and ANNOUNCE (or BLUFF, once one is on its way).
const UITheme = preload("res://src/ui/ui_theme.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const PlanUI = preload("res://src/ui/plan_ui.gd")
const PowerIcon = preload("res://src/ui/adventure_feel.gd").PowerIcon

const REST = Color("#8d92b4")

static func showing(game, me: int) -> bool:
	return EnemyPlans.chosen(game, me) and not game.phase in ["mulligan", "over"]

# "ready" (announce one now), "coming", "stopped", "late" (you already made a move this round) or "rest".
static func state(game, me: int) -> String:
	var pl = game.players[me]["plans"]
	if not pl["now"].is_empty():
		return str(pl["now"]["state"])
	if EnemyPlans.vulnerable(game, me):
		return "stopped"
	if game.round_num < int(pl["due"]):
		return "rest"
	return "late" if int(pl.get("acted", -1)) == game.round_num else "ready"

static func words(game, me: int) -> String:
	var pl = game.players[me]["plans"]
	match state(game, me):
		"coming":
			var now = pl["now"]
			var out = "Your scheme: %s\nAt the start of Round %d: %s.\n\nThe hero stops it this round: %s." % [now["name"], int(now["round"]), EnemyPlans.move_words(game, now), EnemyPlans.answer_words(now)]
			return out + ("\n\nPress to swap it for another one (%d mana)." % int(pl["bluff"]) if not now.get("bluffed", false) else "")
		"stopped":
			return "%s was stopped.\nYou are Vulnerable: your Nexus takes %d%% more damage until the end of Round %d." % [str(pl["last"].get("name", "Your scheme")), int(pl["vulnerable"]), int(pl["open_until"])]
		"rest":
			return "Your next scheme is ready in Round %d." % int(pl["due"])
		"late":
			return "A scheme has to be your first move of a round. Announce one when the next round begins."
	return "A scheme is ready. Announce it before you do anything else this round: it lands when the next round starts, unless the hero stops it."

# The strip, drawn as a boss's plan is.
static func make(game, me: int, tall: bool) -> Control:
	var s = PlanUI.Strip.new()
	s.tall = tall
	s.bar = false
	var pl = game.players[me]["plans"]
	var art = str(pl["list"][0].get("art", ""))
	match state(game, me):
		"coming":
			var now = pl["now"]
			art = now["art"]
			s.tint = PlanUI.OWN
			s.title = "YOUR SCHEME: " + str(now["name"]).to_upper()
			s.line = EnemyPlans.move_words(game, now)
			s.ask = "They stop it: " + s._small_first(EnemyPlans.answer_words(now))
			s.got = int(now["got"])
			s.need = int(now["need"])
			s.half = EnemyPlans.is_half(game, now)
			s.bar = now["answer"] in ["nexus", "kill", "board", "cards"]
		"stopped":
			s.state = "stopped"
			s.tint = PlanUI.DANGER
			s.title = "YOU ARE VULNERABLE"
			s.line = "Your Nexus takes %d%% more damage" % int(pl["vulnerable"])
			s.ask = "Until the end of Round %d" % int(pl["open_until"])
		"rest":
			s.tint = REST
			s.title = "SCHEMES"
			s.line = "The next one is ready in Round %d" % int(pl["due"])
			s.ask = "Look at them" if not UITheme.touch else "Tap to look"
		"late":
			s.tint = REST
			s.title = "SCHEME READY"
			s.line = "Only as your first move of a round"
			s.ask = "Next round"
		_:
			s.tint = UITheme.GOLD_BRIGHT
			s.title = "ANNOUNCE A SCHEME"
			s.line = "It lands when the next round starts"
			s.ask = "Choose one"
	s.finish(art)
	if state(game, me) == "ready":
		_glow(s)
	return s

# Ready: the strip breathes until you have chosen (or moved).
static func _glow(strip):
	if UITheme.reduced_motion:
		return
	strip.ready.connect(func():
		var t = strip.create_tween().set_loops()
		t.tween_property(strip, "self_modulate", Color(1.35, 1.3, 1.15), 0.6).set_trans(Tween.TRANS_SINE)
		t.tween_property(strip, "self_modulate", Color.WHITE, 0.6).set_trans(Tween.TRANS_SINE))

# All four schemes over the battle. A press anywhere else, or Back, closes it.
class Board extends Button:
	const BLEED = 600.0
	var use = Callable()   # (BattleScreen.use_ultimate asks an open card for it)
	var box = null
	var _done = Callable()

	func setup(ui, announce: Callable, shut: Callable):
		name = "SchemePanel"
		flat = true
		focus_mode = Control.FOCUS_NONE
		z_index = 60
		set_meta("back", true)
		_done = shut
		pressed.connect(func(): _done.call())
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, UITheme.box(Color(0.004, 0.006, 0.03, 0.62), Color.TRANSPARENT, 0, 0))
		set_anchors_preset(Control.PRESET_FULL_RECT)
		offset_left = -BLEED   # over the page's margins too
		offset_top = -BLEED
		offset_right = BLEED
		offset_bottom = BLEED
		var middle = CenterContainer.new()
		middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(middle)
		middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box = PanelContainer.new()
		box.name = "SchemeBox"
		box.mouse_filter = Control.MOUSE_FILTER_STOP
		box.add_theme_stylebox_override("panel", UITheme.panel_box(12))
		middle.add_child(box)
		var game = ui.game
		var me = ui.ME
		var pl = game.players[me]["plans"]
		var now = pl["now"]
		var upright = UITheme.upright
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 8 if upright else 12)
		box.add_child(col)
		var top = HBoxContainer.new()
		top.add_theme_constant_override("separation", 14)
		col.add_child(top)
		var t = ui._add_label(top, "YOUR SCHEMES", 24)
		UITheme.heading(t, 24, PlanUI.OWN.lightened(0.25), 2, 800)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UITheme.back(ui._add_button(top, "Close", func(): _done.call()))
		var wide = 520.0 if upright else 4 * _cell() + 36.0
		var say = _wrap(ui._add_label(col, _head(game, me), 15, UITheme.DIM), wide)
		say.name = "SchemeWords"
		var grid = GridContainer.new()
		grid.columns = 1 if upright else 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 8)
		col.add_child(grid)
		for plan in pl["list"]:
			_scheme(ui, grid, game, me, plan, now, announce, upright)
		if ui.is_inside_tree() and not UITheme.reduced_motion:
			modulate.a = 0.0
			create_tween().tween_property(self, "modulate:a", 1.0, 0.12)

	func _cell() -> float:
		return 262.0 if UITheme.phone_battle else 236.0

	func _head(game, me) -> String:
		var pl = game.players[me]["plans"]
		if pl["now"].is_empty() or pl["now"]["state"] == "stopped":
			return "Announce one before you do anything else in a round. It lands when the next round starts, unless the hero stops it first."
		if pl["now"].get("bluffed", false):
			return "You have already bluffed with this one."
		return "Bluff: pay %d mana to swap it for another one. The hero has to start over." % int(pl["bluff"])

	func _wrap(l, wide) -> Label:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wide
		return l

	func _scheme(ui, grid, game, me, plan, now, announce, upright):
		var id = str(plan["id"])
		var why = EnemyPlans.why_not(game, me, id) if not ui.watching else "You are watching."
		var bluff = not now.is_empty()
		var mine = bluff and now["id"] == id
		var would = now if mine else EnemyPlans.preview(game, me, id)
		var tile = PanelContainer.new()
		tile.name = "Scheme_" + id
		tile.add_theme_stylebox_override("panel", UITheme.glass(mine))
		grid.add_child(tile)
		var row = BoxContainer.new()
		row.vertical = not upright
		row.add_theme_constant_override("separation", 12 if upright else 8)
		tile.add_child(row)
		var icon = PowerIcon.new().setup(ArtFolder.find("powers", str(plan.get("art", ""))), PlanUI.OWN if why == "" or mine else REST, 84.0 if upright else 96.0)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var words = VBoxContainer.new()
		words.add_theme_constant_override("separation", 3)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var room = 396.0 if upright else _cell() - 32.0
		var title = _wrap(ui._add_label(words, str(plan["name"]), 19), room)
		UITheme.heading(title, 19, Color.WHITE, 0, 800)
		if would.is_empty():
			_wrap(ui._add_label(words, "Nothing for it to work on now.", 15, UITheme.DIM), room)
		else:
			_wrap(ui._add_label(words, EnemyPlans.move_words(game, would) + ".", 16, UITheme.TEXT), room)
			_wrap(ui._add_label(words, "They stop it: %s." % EnemyPlans.answer_words(would), 14, PlanUI.DANGER.lightened(0.25)), room)
		if not upright:
			var gap = Control.new()
			gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
			words.add_child(gap)
		if why == "":
			var b = ui._add_button(words, "BLUFF (%d MANA)" % int(game.players[me]["plans"]["bluff"]) if bluff else "ANNOUNCE", announce.bind(id))
			(UITheme.pick if bluff else UITheme.primary).call(b)
			b.name = "SchemeGo_" + id
			b.custom_minimum_size = Vector2(0, 50 if UITheme.touch else 42)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		elif not would.is_empty():
			var l = _wrap(ui._add_label(words, why, 14, PlanUI.OWN if mine else UITheme.DIM), room)
			l.name = "SchemeWhy_" + id
