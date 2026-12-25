extends RefCounted
# What the battle screen shows of the lethal watch (lethal_watch.gd):
# - a ribbon on your hero, under its name: red when the enemy's next attack defeats you even if you block well
#   ("LETHAL NEXT ROUND"), amber when only blocking saves you ("BLOCK NEXT ROUND"); a hover or tap says why
# - the empty lane's Attack with all button says WINNING ATTACK when an attack of yours wins whatever the enemy blocks;
#   it lines that attack up, and sending it stays your move
# - an attack you lined up yourself reads LETHAL over the enemy's Nexus, without "if unblocked", when blocks can't stop it
# The sums play whole fights out, so they are done once a move, a step a frame after the redraw, and then put on the
# page that is there (`dress`); a redraw in the same moment of the battle shows them at once.
const LethalWatch = preload("res://src/ui/lethal_watch.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")

const RED = Color("#ff5a4a")
const AMBER = Color("#ffb84d")
const RIBBON_H = 24.0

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
	if key[-1].is_empty():
		_seen["win"] = LethalWatch.win(ui.game, ui.ME)
	else:
		_seen["holds"] = ui.preview.get("lethal", false) and LethalWatch.holds(ui.game, ui.ME, key[-1])
	_seen["key"] = key

func threat() -> Dictionary:
	if _seen.has("threat"):
		return _seen["threat"]
	if ui.game.phase == "main" and _said.get("game", 0) == ui.game.get_instance_id() and _said["round"] == ui.game.round_num:
		return _said["threat"]
	return {}

func win() -> Dictionary:
	return _seen.get("win", {})

# Puts what is known on the page that is there.
func dress():
	_ribbon()
	if _seen.get("holds", false) and not ui.preview.is_empty():
		ui.preview["sure"] = true
		if is_instance_valid(ui.aim):
			ui.aim.queue_redraw()
	if win().is_empty():
		return
	var row = ui.lane_rows[ui.ME] if ui.lane_rows.size() > ui.ME else null
	var all = row.get_node_or_null("AttackAll") if is_instance_valid(row) else null
	if all != null and not all.has_meta("winning"):
		all.set_meta("winning", true)
		all.text = "\u2694  Winning attack"
		all.tooltip_text = "This attack wins even if the enemy blocks.\n" + answers()
		for c in all.pressed.get_connections():
			all.pressed.disconnect(c["callable"])
		all.pressed.connect(line_up)
	if ui.message == "" and is_instance_valid(ui.prompt_label) and not ui.prompt_label.has_meta("winning"):
		var label = ui.prompt_label
		label.set_meta("winning", true)
		label.text = "You can win now! Press Winning attack, then the dial."
		label.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)

# What could still stop it, as far as anyone can see: how many cards the enemy holds, never which.
func answers() -> String:
	var foe = ui.game.players[ui.FOE]
	var cards = foe["hand"].size()
	if cards == 0 or int(foe["mana"]) + int(foe["spell_mana"]) <= 0:
		return "The enemy has no card it could answer with."
	return "Only a card from its hand could stop it (it holds %d)." % cards

func line_up():
	var plan = win()
	if plan.is_empty():
		return
	ui.attack_group = {}
	ui.attack_lanes = {}
	for e in plan["entries"]:
		ui.attack_group[e["attacker"]] = int(e.get("challenge", -1))
		if e.has("lane"):
			ui.attack_lanes[e["attacker"]] = e["lane"]
	ui.selected_unit = -1
	ui.message = ""
	ui.tap_refresh()

# ---------- the ribbon ----------
static func title(t: Dictionary) -> String:
	if t.is_empty():
		return ""
	if t["when"] == "start":
		return "DEFEAT NEXT ROUND"
	return ("LETHAL" if t["level"] == "sure" else "BLOCK") + (" THIS ROUND" if t["when"] == "now" else " NEXT ROUND")

func words(t: Dictionary) -> String:
	if t["when"] == "start":
		return "You will be defeated as the next round begins, unless something changes: an empty deck, or a power or unit on the table, finishes you.\n\nCards you can't see are not counted."
	var health = int(ui.game.players[ui.ME]["nexus"])
	var text = "The enemy can defeat you %s.\n" % ("this round" if t["when"] == "now" else "next round")
	var who = "Its unit on the table" if int(t["units"]) == 1 else "Its %d units on the table" % int(t["units"])
	if int(t["damage"]) >= health:
		text += "%s can hit for %d and you have %d health. " % [who, int(t["damage"]), health]
	else:
		text += "%s and what they set off are enough to finish you. " % who
	text += "Blocking alone won't save you: add blockers, heal, or take some of them out." if t["level"] == "sure" else "Blocking can still save you: keep your blockers alive."
	return text + "\n\nOnly the table is counted, not the cards in its hand."

func _ribbon():
	var hero = ui.hero_widgets[ui.ME]
	if not is_instance_valid(hero):
		return
	var old = hero.get_node_or_null("LethalRibbon")
	var t = threat()
	if old != null:
		if old.get_meta("threat") == t:
			return
		hero.remove_child(old)
		old.queue_free()
	if t.is_empty():
		return
	var sure = t["level"] == "sure"
	var b = Button.new()
	b.name = "LethalRibbon"
	b.text = title(t)
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("threat", t)
	b.set_meta("tap_tip", true)
	b.set_meta("compact", true)
	var ink = Color.WHITE if sure else AMBER
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var box = UITheme.box(Color(0.62, 0.05, 0.05, 0.95) if sure else Color(0.16, 0.09, 0.02, 0.93), RED if sure else AMBER, 2, 8)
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
	var text = words(t)
	b.tooltip_text = text
	b.mouse_entered.connect(ui._on_inspect.bind(text))
	b.pressed.connect(ui._on_inspect.bind(text))
	hero.add_child(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	b.offset_left = 3
	b.offset_right = -3
	b.offset_top = HeroPanel.PLATE_H + 6.0
	for c in hero.get_children():   # a throne or a keep on this shoulder (small_lands_ui.gd): under it
		if str(c.name).begins_with("ThroneBadge") or str(c.name).begins_with("KeepBadge"):
			if c.position.y < hero.custom_minimum_size.y / 2.0:
				b.offset_top = maxf(b.offset_top, c.position.y + c.size.y + 4.0)
	b.offset_bottom = b.offset_top + RIBBON_H
