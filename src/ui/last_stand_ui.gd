extends RefCounted
# How a last stand looks (src/engine/last_stand.gd): the blow lands and your Nexus holds, the table flashes gold and
# LAST STAND takes the place of the new round's banner; while the final round lasts the screen's edges burn gold instead
# of red, a chip in the top bar says what is at stake and the prompt repeats it. Everything is drawn in code or reuses
# the painted effects and sounds the game already has.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const LastStand = preload("res://src/engine/last_stand.gd")
const GOLD = Color("#ffc24a")
const EMBER = Color(1.0, 0.55, 0.08)   # the edges of the final round
const HOLDS = 0.75     # how long "your Nexus holds" stands before the banner
const LAND = 0.12      # the banner's slam after the flash
const EDGE_STRENGTH = 0.7

# The steps a last stand adds to a battle's animation plan (BattleFx.plan). The banner replaces the new round's own.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var clear_at = 0.0
	for e in events:
		if str(e.get("t", "")) != "last_stand":
			continue
		var p = int(e["p"])
		if e["how"] == "due":
			var at = 0.1
			for st in out:
				if st["anim"] == "nexus_hit" and int(st.get("side", -1)) == p:
					at = max(at, float(st["at"]) + 0.05)
			more.append({"anim": "stand_holds", "at": at, "side": p, "full": full})
			clear_at = at + HOLDS
		else:
			out = out.filter(func(st): return st["anim"] != "round")
			more.append({"anim": "last_stand", "at": clear_at, "side": p, "full": full})
	return out + more

static func play(layer: Control, s: Dictionary, orb, center: Vector2):
	var at = float(s["at"])
	var spot = orb.get_global_rect().get_center() if is_instance_valid(orb) else center
	match s["anim"]:
		"stand_holds":
			Painted.play(layer, "shield", spot, at, {"scale": 1.3, "tint": GOLD, "seed": 7})
			Juice.ring(layer, spot, GOLD, at, 1.9)
			if s["full"]:
				Juice.ring(layer, spot, Color(1, 1, 1), at + 0.12, 2.6)
		"last_stand":
			var mine = int(s["side"]) == 0
			var hue = GOLD if mine else Color("#ff6a4a")
			if s["full"]:
				Juice.screen_flash(layer, Color(1.0, 0.8, 0.4), at, 0.4)
				Painted.play(layer, "round_sweep", center, at, {"scale": 1.3, "seed": 3, "tint": hue})
				Painted.play(layer, "level_up", spot, at + LAND, {"scale": 1.1, "seed": 4, "tint": hue})
			Juice.callout(layer, LastStand.NAME if mine else "ENEMY " + LastStand.NAME, center, at + LAND, hue, 44 if UITheme.upright else 64, s["full"],
				"Win this round, or fall" if mine else "Survive this round", 1.5)

# The final round is on for side `me`.
static func fighting(game, me: int) -> bool:
	return game != null and int(game.stand_side) == me and game.phase != "over"

static func rules_text(game, side: int) -> String:
	var n = LastStand.might(game, side)
	var times = {1.5: "half again", 2.0: "twice"}.get(n, "%.1f times" % n)
	return "Last stand\nThe final round. Your Nexus can't break, and your allies and all your damage hit %s as hard. Win before this round ends, or the battle is lost. It comes once in an adventure." % times

static func chip(ui, bar, me: int) -> Variant:
	if not fighting(ui.game, me):
		return null
	var c = Button.new()
	c.name = "LastStandChip"
	c.text = ("LAST STAND x" if UITheme.upright else "LAST STAND: DAMAGE x") + str(snappedf(LastStand.might(ui.game, me), 0.1)).trim_suffix(".0")
	c.focus_mode = Control.FOCUS_NONE
	UITheme.chip(c, false)
	c.add_theme_color_override("font_color", GOLD)
	var text = rules_text(ui.game, me)
	c.tooltip_text = text
	c.mouse_entered.connect(ui._on_inspect.bind(text))
	c.pressed.connect(ui._on_inspect.bind(text))
	c.set_meta("tap_tip", true)
	bar.add_child(c)
	return c

# What the prompt says in the final round while it is your move ("" = its usual words).
static func prompt(game, me: int) -> String:
	if not fighting(game, me) or game.phase != "main" or not game.stack.is_empty():
		return ""
	return "Last stand: win this round or fall. " + ("Attack with everything!" if game.can_attack(me) else "Ending the round ends the battle.")
