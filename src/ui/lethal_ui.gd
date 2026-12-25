extends RefCounted
# What the battle screen shows of the lethal watch (lethal_watch.gd):
# - a ribbon on your hero, under its name: red when the enemy's next attack defeats you even if you block well
#   ("LETHAL NEXT ROUND"), amber when only blocking saves you ("BLOCK NEXT ROUND"); a hover or tap says why
# - a gold ribbon on the enemy's hero ("YOU CAN WIN") when an attack of yours wins whatever the enemy blocks, and what is
#   left to do for it beside the dial, until that attack is lined up. It is words only: attacking stays your own hands'
#   work, with no button for it (Thomas, 2026-12-25)
# - an attack you lined up yourself reads LETHAL over the enemy's Nexus, without "if unblocked", when blocks can't stop it
# The sums play whole fights out, so they are done once a move, a step a frame after the redraw, and then put on the
# page that is there (`dress`); a redraw in the same moment of the battle shows them at once.
const LethalWatch = preload("res://src/ui/lethal_watch.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const UltimateUI = preload("res://src/ui/ultimate_ui.gd")

const RED = Color("#ff5a4a")
const AMBER = Color("#ffb84d")
const INK = Color("#2a1604")
const RIBBON_H = 24.0
const LOW_HERO = 130.0   # an upright phone's enemy panel

var ui
var _seen = {}      # {"key", "threat", "win", "holds"}: what was worked out for this moment of the battle
var _said = {}      # the last threat of this round: it stays up while a spell waits
var _serial = 0

func _init(host):
	ui = host

# Lessons and puzzles are yours to solve, replays are over, and two people at one screen need no hints about each other.
func on() -> bool:
	return ui.game != null and ui.ai_enabled and not ui.watching and ui.tutorial == null and not ui.battle_config.has("puzzle")

func _key() -> Array:
	var g = ui.game
	var units = []
	for p in range(2):
		for u in g.players[p]["board"]:
			units.append([u["uid"], u["card"], g.power_of(u), g.health_of(u), u["stunned"], g.can_be_attacker(u)])
	return [g.get_instance_id(), g.history.size(), g.round_num, g.priority, g.players[0]["nexus"], g.players[1]["nexus"],
		g.players[0]["attack_token"], g.players[1]["attack_token"], units, _entries()]

func _entries() -> Array:
	return ui._board_part().attack_entries() if not ui.attack_group.is_empty() else []

# After every redraw of the battle.
func watch():
	_serial += 1
	if not on():
		_seen = {}
		_said = {}
		return
	if not LethalWatch.readable(ui.game):
		_seen = {}
		dress()
		return
	var key = _key()
	if _seen.get("key") == key:
		dress()
		return
	_seen = {}
	dress()
	if not ui.is_inside_tree():   # tests: at once
		_work(key, 0)
		_work(key, 1)
		dress()
		return
	var mine = _serial
	for step in range(2):
		if not ui.is_inside_tree():   # the game was closed in between
			return
		await ui.get_tree().process_frame
		if mine != _serial or ui.screen != "combat" or ui.game == null or _key() != key:
			return
		_work(key, step)
		dress()

func _work(key, step: int):
	if step == 0:
		_seen = {"threat": LethalWatch.threat(ui.game, ui.ME)}
		_said = {"game": ui.game.get_instance_id(), "round": ui.game.round_num, "threat": _seen["threat"]}
		return
	_seen["holds"] = not key[-1].is_empty() and ui.preview.get("lethal", false) and LethalWatch.holds(ui.game, ui.ME, key[-1])
	if not _seen["holds"]:   # nothing lined up yet, or not all that it takes
		_seen["win"] = LethalWatch.win(ui.game, ui.ME)
	_seen["key"] = key

func threat() -> Dictionary:
	if _seen.has("threat"):
		return _seen["threat"]
	if ui.game.phase == "main" and _said.get("game", 0) == ui.game.get_instance_id() and _said["round"] == ui.game.round_num:
		return _said["threat"]
	return {}

func win() -> Dictionary:
	return _seen.get("win", {})

# The attack that is lined up wins whatever the enemy blocks.
func holds() -> bool:
	return _seen.get("holds", false)

# Puts what is known on the page that is there.
func dress():
	_ribbons()
	ui._queue_music()   # the music knows it too (drama/battle_music.gd)
	if _seen.get("holds", false) and not ui.preview.is_empty():
		ui.preview["sure"] = true
		if is_instance_valid(ui.aim):
			ui.aim.queue_redraw()
	var steps = next_steps()
	if not steps.is_empty() and ui.message == "" and is_instance_valid(ui.prompt_label) and not ui.prompt_label.has_meta("winning"):
		var label = ui.prompt_label
		label.set_meta("winning", true)
		label.text = "You can win now! %s." % steps[0]
		label.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)

# What is left to do for the winning attack, in order: send the units, put them in their lanes (living ground), pull the
# blockers away.
func next_steps() -> Array:
	var out = []
	var plan = win().get("entries", [])
	var missing = plan.filter(func(e): return not ui.attack_group.has(e["attacker"]))
	if missing.size() > 1:
		out.append("Swipe up on the table to attack with everyone")
	elif missing.size() == 1:
		out.append("Drag %s up to attack" % _named(missing[0]["attacker"]))
	for e in plan:
		if e.has("lane") and int(ui.attack_lanes.get(e["attacker"], e["lane"])) != int(e["lane"]):
			out.append("Move %s to the %s lane" % [_named(e["attacker"]), Battlefield.PLACES[int(e["lane"])]])
	for e in plan:
		var foe = int(e.get("challenge", -1))
		if foe != -1 and int(ui.attack_group.get(e["attacker"], -1)) != foe:
			out.append("Drag the enemy %s onto %s" % [_named(foe), _named(e["attacker"])])
	if out.is_empty() and not plan.is_empty():
		out.append("Press the dial")
	return out

func _named(uid) -> String:
	return ui._board_part()._unit_name(uid)

func win_words() -> String:
	var steps = next_steps()
	var text = "You have an attack that wins, even if the enemy blocks.\n"
	for i in range(steps.size()):
		text += "\n%d. %s." % [i + 1, steps[i]]
	if steps[-1] != "Press the dial":
		text += "\n%d. Press the dial." % (steps.size() + 1)
	return text + "\n\n" + answers()

# What could still stop it, as far as anyone can see: how many cards the enemy holds, never which.
func answers() -> String:
	var foe = ui.game.players[ui.FOE]
	var cards = foe["hand"].size()
	if cards == 0 or int(foe["mana"]) + int(foe["spell_mana"]) <= 0:
		return "The enemy has no card it could answer with."
	return "Only a card from its hand could stop it (it holds %d)." % cards

# ---------- the ribbons ----------
static func title(t: Dictionary) -> String:
	if t.is_empty():
		return ""
	if t["when"] == "start":
		return "DEFEAT NEXT ROUND"
	return ("LETHAL" if t["level"] == "sure" else "BLOCK") + (" THIS ROUND" if t["when"] == "now" else " NEXT ROUND")

func words(t: Dictionary) -> String:
	if t["when"] == "start":
		return "You will be defeated as the next round begins, unless something changes: an empty deck, or a power or unit on the table, finishes you." + _plan_words(t) + "\n\nCards you can't see are not counted."
	var now = int(ui.game.players[ui.ME]["nexus"])
	var health = int(t.get("health", now))
	var have = "you have %d health" % now if health == now else "you will have %d of your %d health" % [health, now]
	var text = "The enemy can defeat you %s.\n" % ("this round" if t["when"] == "now" else "next round")
	var who = "Its unit on the table" if int(t["units"]) == 1 else "Its %d units on the table" % int(t["units"])
	if int(t["damage"]) >= health:
		text += "%s can hit for %d and %s. " % [who, int(t["damage"]), have]
	else:
		text += "%s and what they set off are enough to finish you. " % who
	text += "Blocking alone won't save you: add blockers, heal, or take some of them out." if t["level"] == "sure" else "Blocking can still save you: keep your blockers alive."
	return text + _plan_words(t) + "\n\nOnly the table is counted, not the cards in its hand."

# What a boss's announced plan has to do with it.
func _plan_words(t: Dictionary) -> String:
	if not t.has("plan"):
		return ""
	var left = {"": "you are safe from this", "block": "blocking can save you"}.get(t["without"], "") if t["without"] != t["level"] else ""
	return "\n\nIts plan %s is counted. %s" % [t["plan"], "Stopping it alone won't be enough." if left == "" else "Stop it and %s." % left]

func _ribbons():
	var t = threat()
	var sure = t.get("level") == "sure"
	_ribbon(ui.ME, "LethalRibbon", title(t), words(t) if not t.is_empty() else "", Color.WHITE if sure else AMBER,
		Color(0.62, 0.05, 0.05, 0.95) if sure else Color(0.16, 0.09, 0.02, 0.93), RED if sure else AMBER)
	var can = not win().is_empty()
	_ribbon(ui.FOE, "WinRibbon", "YOU CAN WIN" if can else "", win_words() if can else "", INK, UITheme.GOLD_BRIGHT, Color.WHITE)

# A side's ribbon says `text` ("" takes it away); a hover or tap opens `why`.
func _ribbon(side: int, id: String, text: String, why: String, ink: Color, ground: Color, rim: Color):
	var hero = ui.hero_widgets[side]
	if not is_instance_valid(hero):
		return
	var old = hero.get_node_or_null(id)
	if old != null:
		if old.text == text and old.tooltip_text == why:
			return
		hero.remove_child(old)
		old.queue_free()
	if text == "":
		return
	var b = Button.new()
	b.name = id
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("tap_tip", true)
	b.set_meta("compact", true)
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var box = UITheme.box(ground, rim, 2, 8)
		for m in ["content_margin_left", "content_margin_right"]:
			box.set(m, 4)
		for m in ["content_margin_top", "content_margin_bottom"]:
			box.set(m, 1)
		b.add_theme_stylebox_override(st, box)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, ink)
	var font = UITheme.ui_font(700, 1)
	if font != null:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 12)
	b.tooltip_text = why
	b.mouse_entered.connect(ui._on_inspect.bind(why))
	b.pressed.connect(ui._on_inspect.bind(why))
	hero.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	b.offset_left = 3
	b.offset_right = -3
	b.offset_top = HeroPanel.PLATE_H + 6.0
	# under what already hangs on this shoulder: a throne or a keep (small_lands_ui.gd), a boss's guard, a foe's title
	for c in hero.get_children():
		if ["ThroneBadge", "KeepBadge", "GuardBar", "GrudgeTitle", "EchoTitle"].any(func(n): return str(c.name).begins_with(n)):
			if c.position.y < hero.custom_minimum_size.y / 2.0:
				b.offset_top = maxf(b.offset_top, c.position.y + c.size.y + 4.0)
	for c in hero.get_children():   # beside the dial of a boss's Ultimate
		if c is UltimateUI.Meter and c.position.y < b.offset_top + RIBBON_H:
			b.offset_right = c.position.x - hero.custom_minimum_size.x - 3.0
	if side == ui.FOE and b.offset_top > HeroPanel.PLATE_H + 6.0 and hero.custom_minimum_size.y < LOW_HERO:
		b.offset_top = 1.0   # no room over the gem on an upright phone, and a boss's plan stands under the panel: on its name
	b.offset_bottom = b.offset_top + RIBBON_H
