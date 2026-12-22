extends RefCounted
# What the ten champions of the small lands add to the battle screen (rules: src/engine/small_lands.gd): the second
# throne's gem and the Nexus's Power on a hero's painting, and the chips CHANGE THRONES, BRIBES and DOMINOES in the top
# bar. Each shows only while its rule is on.
const UITheme = preload("res://src/ui/ui_theme.gd")
const SmallLands = preload("res://src/engine/small_lands.gd")
const Juice = preload("res://src/ui/battle_juice.gd")

const SEATS = ["Stone Throne", "Glass Throne"]
const SEAT_COLOURS = [Color("#c9ced8"), Color("#8fe6ff")]
const POWER = Color("#ffb35a")
const BADGE = Vector2(48, 44)
const SHOULDER = 46.0   # from the panel's top: under the plate and a guard bar
const ROOM = 150.0      # the least height of a panel with room for a badge over its gem

# ---------- On the painting ----------
# A small gem with a number: the health of the throne nobody sits on, or the Power of a Nexus that fights.
class Badge extends Button:
	var kind = ""      # throne, keep
	var number = 0
	var tone = Color.WHITE
	var live = false   # it can be pressed now
	func setup(what: String, n: int, colour: Color, can: bool):
		kind = what
		number = n
		tone = colour
		live = can
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = BADGE
		size = BADGE
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can else Control.CURSOR_ARROW
		return self
	func _shape(grow: float) -> PackedVector2Array:
		var c = size / 2.0
		var pts = PackedVector2Array()
		if kind == "throne":   # a tall-backed chair
			for q in [Vector2(-0.30, 0.46), Vector2(-0.30, -0.28), Vector2(0, -0.50), Vector2(0.30, -0.28), Vector2(0.30, 0.46)]:
				pts.append(c + q * (size.y + grow))
		else:                  # a shield with battlements
			for q in [Vector2(-0.44, -0.44), Vector2(-0.22, -0.44), Vector2(-0.22, -0.32), Vector2(-0.09, -0.32), Vector2(-0.09, -0.44), Vector2(0.09, -0.44),
					Vector2(0.09, -0.32), Vector2(0.22, -0.32), Vector2(0.22, -0.44), Vector2(0.44, -0.44), Vector2(0.44, 0.12), Vector2(0, 0.50), Vector2(-0.44, 0.12)]:
				pts.append(c + q * (size.y + grow))
		return pts
	func _draw():
		var gone = kind == "throne" and number <= 0
		var ink = tone.darkened(0.55) if gone else tone
		draw_colored_polygon(_shape(4.0), Color(0, 0, 0, 0.7))
		draw_colored_polygon(_shape(0.0), Color(ink.darkened(0.62), 0.96))
		var rim = _shape(0.0)
		rim.append(rim[0])
		draw_polyline(rim, UITheme.GOLD if live else ink, 2.4 if live else 1.6, true)
		var font = UITheme.display(700)
		var text = str(number) if not gone else "-"
		var fs = 19
		var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at = Vector2((size.x - w) / 2.0, size.y / 2.0 + 7.0)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.85))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink.lightened(0.35))

static func throne_words(game, side: int, mine: bool) -> String:
	var t = game.players[side].get("throne", {})
	if t.is_empty():
		return ""
	var here = SEATS[clampi(int(t["seat"]), 1, 2) - 1]
	var there = SEATS[2 - clampi(int(t["seat"]), 1, 2)]
	var text = "%s on the %s. The %s %s." % ["You sit" if mine else "The enemy sits", here, there,
		"has %d of %d health" % [int(t["nexus"]), int(t["max"])] if int(t["nexus"]) > 0 else "has fallen"]
	return text + ("\nPress to change thrones, once a round. You lose only when both have fallen." if mine else "\nIt loses only when both have fallen.")

static func keep_words(game, side: int, mine: bool) -> String:
	var k = game.players[side].get("keep", {})
	var kws = []
	for kw in k.get("keywords", []):
		kws.append(str(game.db.keywords.get("base:" + str(kw), game.db.keywords.get(str(kw), {})).get("name", str(kw).capitalize())))
	return "%s Nexus fights with %d Power%s.\nIt strikes back at units that strike it, and strikes the weakest enemy when %s." % [
		"Your" if mine else "The enemy's", int(k.get("power", 0)), " and " + ", ".join(PackedStringArray(kws)) if not kws.is_empty() else "",
		"you attack" if mine else "it attacks"]

# Puts the badges on a side's hero, in a row: on its right shoulder where the painting is tall enough, else right under
# the panel, so they never lie on the Nexus's number.
static func badges(ui, hero: Control, side: int):
	var pl = ui.game.players[side]
	var mine = side == ui.ME
	var row = []
	if pl.has("throne"):
		var other = 2 - clampi(int(pl["throne"]["seat"]), 1, 2)
		var can = mine and not ui.watching and SmallLands.can_change_throne(ui.game, side)
		var b = Badge.new().setup("throne", int(pl["throne"]["nexus"]), SEAT_COLOURS[other], can)
		b.name = "ThroneBadge%d" % side
		b.pressed.connect(func():
			if can:
				ui._do({"type": "throne", "player": side}))
		row.append([b, throne_words(ui.game, side, mine)])
	if SmallLands.keep_power(ui.game, side) > 0:
		var b = Badge.new().setup("keep", SmallLands.keep_power(ui.game, side), POWER, false)
		b.name = "KeepBadge%d" % side
		row.append([b, keep_words(ui.game, side, mine)])
	var shown = []
	for r in row:
		var b = r[0]
		b.tooltip_text = r[1]
		b.mouse_entered.connect(ui._on_inspect.bind(r[1]))
		hero.add_child(b)
		shown.append(b)
	if shown.is_empty():
		return
	var place = func():
		var ends = hero.size.x - 2.0 - (56.0 if not mine and pl.has("ult") and not UITheme.upright else 0.0)   # left of a boss's Ultimate
		for i in range(shown.size()):
			if hero.size.y >= ROOM:
				shown[i].position = Vector2(ends - (i + 1) * (BADGE.x + 2.0), SHOULDER)
			elif not mine and not UITheme.upright:   # (your panel is right under it: beside it, on the table's edge)
				shown[i].position = Vector2(hero.size.x + 4.0, hero.size.y - (i + 1) * (BADGE.y + 2.0))
			else:
				shown[i].position = Vector2(2.0 + i * (BADGE.x + 4.0), hero.size.y + 3.0)
	hero.resized.connect(place)
	place.call()

# ---------- In the top bar ----------
static func chips(ui, bar):
	if ui.game == null:
		return
	_throne_chip(ui, bar)
	_bribe_chip(ui, bar)
	_domino_chip(ui, bar)

static func _chip(ui, bar, id: String, text: String, words: String, lit: bool, ink: Color) -> Button:
	var chip = Button.new()
	chip.name = id
	chip.text = text
	chip.focus_mode = Control.FOCUS_NONE
	UITheme.chip(chip, lit)
	if not lit:   # (a lit chip is gold: its letters stay dark)
		chip.add_theme_color_override("font_color", ink)
	chip.tooltip_text = words
	chip.mouse_entered.connect(ui._on_inspect.bind(words))
	bar.add_child(chip)
	return chip

static func _throne_chip(ui, bar):
	var pl = ui.game.players[ui.ME]
	if ui.watching or not pl.has("throne") or int(pl["throne"]["nexus"]) <= 0:
		return
	var can = SmallLands.can_change_throne(ui.game, ui.ME)
	var to = SEATS[2 - clampi(int(pl["throne"]["seat"]), 1, 2)]
	var chip = _chip(ui, bar, "ThroneChip", "THRONES" if UITheme.upright else to.to_upper(), throne_words(ui.game, ui.ME, true), can, UITheme.GOLD)
	chip.disabled = not can
	chip.pressed.connect(func(): ui._do({"type": "throne", "player": ui.ME}))

# Bribes (Cosimo): what the purse holds, and whether your Bribes are paid. Off adds "bribe": false to your plays.
static func _bribe_chip(ui, bar):
	if ui.watching or not ui.game.players[ui.ME]["hand"].any(func(id): return ui.game.card(id).has("bribe")):
		return
	var gold = SmallLands.purse(ui.game, ui.ME)
	var words = "Your purse holds %d gold.\n%s" % [gold, "Bribes are off: your cards are played without them, and you keep the gold. Press to turn them on." if ui.bribe_off
		else "Bribes are on: a card pays its Bribe when you play it, if you have the gold. Press to turn them off."]
	var chip = _chip(ui, bar, "BribeChip", ("%d GOLD: %s" if UITheme.upright else "%d GOLD  BRIBES: %s") % [gold, "OFF" if ui.bribe_off else "ON"], words, not ui.bribe_off,
		UITheme.FAINT if ui.bribe_off else UITheme.GOLD)
	chip.pressed.connect(func():
		ui.bribe_off = not ui.bribe_off
		ui._refresh())

# Dominoes (Dominy): the row you have set up this round, the last one first.
static func _domino_chip(ui, bar):
	var row = []
	for id in ui.game.players[ui.ME].get("line", []):
		if ui.game.card(id).has("tumble"):
			row.push_front(str(ui.game.card(id).get("name", "")))
	if row.is_empty():
		return
	_chip(ui, bar, "DominoChip", "DOMINOES: %d" % row.size(), "Dominoes you have set up this round, the last one first:\n" + "\n".join(PackedStringArray(row)), false, UITheme.GOLD)

# ---------- What happened, in the animation plan and the History ----------
# One engine event of these rules in words: {side, colour, card, pop, text} or {}. BattleFx pops `pop` over the side's
# hero, BoardHistory writes `text` down.
static func note(e: Dictionary, name_of := Callable()) -> Dictionary:
	var card = str(e.get("card", ""))
	var named = str(name_of.call(card)) if name_of.is_valid() and card != "" else ""
	var side = int(e.get("p", 0))
	match str(e.get("t", "")):
		"power_stolen":
			return {"side": side, "colour": Color("#c9a2ff"), "card": "", "pop": "Stole %s" % e["name"], "text": "stole the power %s" % e["name"]}
		"bribe":
			return {"side": side, "colour": UITheme.GOLD, "card": "", "pop": "Bribe: %d gold" % int(e["gold"]), "text": "paid a bribe of %d gold" % int(e["gold"])}
		"throne":
			var seat = clampi(int(e["seat"]), 0, 1)
			var raised = e["why"] == "raised"
			return {"side": side, "colour": SEAT_COLOURS[seat], "card": "", "pop": "Second throne" if raised else SEATS[seat],
				"text": "raised a second throne" if raised else "moved to the %s" % SEATS[seat]}
		"rewrite":
			if side == 1:   # what the enemy holds stays hidden
				return {"side": side, "colour": Color("#9fd8ff"), "card": "", "pop": "Card rewritten", "text": "now holds a rewritten card"}
			return {"side": side, "colour": Color("#9fd8ff"), "card": card, "pop": "Card rewritten", "text": "now hold a rewritten %s" % named}
		"tumble":
			return {"side": side, "colour": Color("#d9dde6"), "card": card, "pop": "Domino!", "text": "tumbled %s into play" % named}
		"climb":
			return {}   # (the beasts that burst out show themselves)
		"keep":
			return {"side": side, "colour": POWER, "card": "", "pop": "Nexus Power %d" % int(e["power"]), "text": "raised Nexus Power to %d" % int(e["power"])}
	return {}

# Each kind says it once in one go, with its newest number (a row of dominoes is one line).
static func steps(events: Array, out: Array) -> Array:
	var said = {}
	for e in events:
		var n = note(e)
		if not n.is_empty():
			said["%s%d" % [e["t"], n["side"]]] = n
	var lines = [0, 0]
	var more = []
	for key in said:
		var n = said[key]
		var row = lines[n["side"]]
		lines[n["side"]] += 1
		more.append({"anim": "land_note", "at": 0.35 + 0.25 * row, "side": n["side"], "text": n["pop"], "colour": n["colour"], "row": row})
	return out + more

static func play(layer: Control, s: Dictionary, hero, center: Vector2):
	var spot = hero.get_global_rect().get_center() if is_instance_valid(hero) else center
	Juice.callout(layer, str(s["text"]), spot + Vector2(0, 30.0 * int(s["row"])), float(s["at"]), s["colour"], 20, false, "", 0.9)
