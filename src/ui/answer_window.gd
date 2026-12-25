extends PanelContainer
# The answer window (2026-12-10, Thomas: "a clearer pause where you can answer the enemy's attack or spell before
# it lands"). Whenever the battle waits for your answer to an enemy move, a plate at the right end of the attack
# lanes says what is coming and whether you hold an answer: ENEMY CASTS <spell> (above the spell on the stack),
# ENEMY ATTACKS, ENEMY BLOCKED or BEFORE THE FIGHT. The cards that can answer glow green in your hand as always.
# The rules were already there (rules 3: combat tricks go back and forth until both sides pass); this makes the
# moment readable. main.answer_window_mode() (Settings > Gameplay "Answer window") decides how Auto pass treats it:
#   auto    wait while you hold an answer; with none, the enemy's spell stands on the stack for ANSWER_PAUSE first
#   always  wait every time until you press the dial
#   off     Auto pass lets what you can't answer land at once (the 2.6 behaviour)
#   state(game, me)  pure data (tested): {} or {kind, title, line, answers, enemy}
const UITheme = preload("res://src/ui/ui_theme.gd")

const WIDTH = 236.0
const KINDS = ["spell", "attack", "blocked", "fight"]

var host = null
var info = {}

# What the window says now for player `me`, or {} when the battle is not waiting for an answer to the enemy.
# kind: spell (an enemy spell waits on the stack), attack (the enemy attacks: block or answer first), blocked (your
# attack was blocked: last chance for a trick), fight (the enemy's attack is about to strike).
static func state(game, me: int) -> Dictionary:
	if game == null or game.phase == "over" or game.phase == "mulligan" or game.priority != me or not game.choices.is_empty():
		return {}
	var foe = 1 - me
	var answers = answer_count(game, me)
	var can = answers > 0
	var out = {}
	if not game.stack.is_empty():
		var top = game.stack[game.stack.size() - 1]
		if int(top.get("player", me)) != foe:
			return {}
		var name = str(game.card(str(top.get("card", ""))).get("name", "a spell"))
		var aim = target_text(game, me, top.get("target", -1))
		out = {"kind": "spell", "title": "ENEMY CASTS %s" % name.to_upper(),
			"line": ("%s. " % aim if aim != "" else "") + ("Answer with a Burst or Fast spell, or let it resolve." if can else "Nothing in your hand can answer it.")}
	elif game.phase == "block" and game.attacking_player == foe:
		out = {"kind": "attack", "title": "ENEMY ATTACKS",
			"line": "Drag your units up to block%s, then press the dial." % (", or answer with a spell first" if can else "")}
	elif game.phase == "combat_response" and game.attacking_player == me:
		var blocked = game.attacks.any(func(a): return int(a.get("blocker", -1)) != -1)
		out = {"kind": "blocked", "title": "ENEMY BLOCKED" if blocked else "NO BLOCKS",
			"line": ("Last chance for a combat trick, or start the fight." if can else "Nothing in your hand can change the fight.")}
	elif game.phase == "combat_response" and game.attacking_player == foe:
		out = {"kind": "fight", "title": "BEFORE THE FIGHT",
			"line": ("Answer with a combat spell, or let the fight begin." if can else "Nothing in your hand can change the fight.")}
	else:
		return {}
	out["answers"] = answers
	out["enemy"] = true
	return out

# How many different cards in hand `me` can play right now (the answers).
static func answer_count(game, me: int) -> int:
	var seen = {}
	for a in game.legal_actions(me):
		if a.get("type", "") == "play":
			seen[int(a.get("index", -1))] = true
	return seen.size()

static func target_text(game, me: int, t) -> String:
	if typeof(t) == TYPE_STRING:
		return ""
	if typeof(t) != TYPE_INT and typeof(t) != TYPE_FLOAT:
		return ""
	var n = int(t)
	if n < 0:
		if game.is_nexus_pick(n):
			return "At your Nexus" if n == game.nexus_id(me) else "At its own Nexus"
		return ""
	var u = game.find_unit(n)
	if u == null:
		return ""
	var whose = "your" if int(u.get("owner", me)) == me else "its own"
	return "At %s %s" % [whose, str(game.card(u["card"]).get("name", "unit"))]

# How long an enemy spell you can't answer stands on the stack before Auto pass lets it land (seconds at 1x).
const ANSWER_PAUSE = 1.1

func setup(host_node, s: Dictionary):
	host = host_node
	info = s
	name = "AnswerWindow"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 12
	var can = int(s.get("answers", 0)) > 0
	var rim = Color(1.0, 0.5, 0.42) if s.get("kind", "") != "blocked" else UITheme.GOLD
	var st = UITheme.glow_box(Color(0.03, 0.03, 0.1, 0.94), rim, Color(rim, 0.22), 1, 10, 10)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 7
	st.content_margin_bottom = 8
	add_theme_stylebox_override("panel", st)
	custom_minimum_size.x = WIDTH
	var v = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	var title = Label.new()
	title.name = "AnswerTitle"
	title.text = str(s.get("title", ""))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.heading(title, 14, Color(1.0, 0.78, 0.7) if s.get("kind", "") != "blocked" else UITheme.GOLD_BRIGHT, 2, 800)
	v.add_child(title)
	var line = Label.new()
	line.name = "AnswerLine"
	line.text = str(s.get("line", ""))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", UITheme.fs(12))
	line.add_theme_color_override("font_color", Color("#d4d9f0"))
	v.add_child(line)
	var chip = Label.new()
	chip.name = "AnswerCount"
	var n = int(s.get("answers", 0))
	chip.text = ("%d ANSWER%s IN HAND" % [n, "" if n == 1 else "S"]) if can else "NO ANSWER IN HAND"
	UITheme.heading(chip, 11, Color(0.45, 1.0, 0.6) if can else UITheme.FAINT, 2, 700)
	v.add_child(chip)
	for c in v.get_children():
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self

func _ready():
	_place.call_deferred()
	# and once more when the page has its final layout, just before it is drawn: upright the rows still move after the first
	RenderingServer.frame_pre_draw.connect(_place, CONNECT_ONE_SHOT)
	# a slow breath on the rim while you have an answer to play (not with reduced effects or motion)
	if int(info.get("answers", 0)) > 0 and host != null and host.effects_level() == "full":
		var tw = create_tween().set_loops()
		tw.tween_property(self, "self_modulate", Color(1.15, 1.1, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(self, "self_modulate", Color(1, 1, 1), 0.7).set_trans(Tween.TRANS_SINE)

# At the right end of the attack lanes: above the spell stack when spells wait, else centred on the centre line.
func _place():
	if host == null or not is_inside_tree():
		return
	var lanes = host.lane_rows
	if lanes.size() < 2 or not is_instance_valid(lanes[0]) or not is_instance_valid(lanes[1]):
		return
	var a = lanes[0].get_parent().get_global_rect()
	var b = lanes[1].get_parent().get_global_rect()
	var right = max(a.end.x, b.end.x)
	var top = min(a.position.y, b.position.y)
	var centre_y = (top + max(a.end.y, b.end.y)) / 2.0
	size = get_combined_minimum_size()
	var sv = host.get("stack_view")
	if sv != null and is_instance_valid(sv) and sv.is_inside_tree():
		var y = sv.global_position.y - size.y - 4
		if y >= top - size.y * 0.35:
			global_position = Vector2(right - size.x - 6, y)
		else:
			# no room above the stack inside the lanes (the phone board): at the right end of the enemy's back row,
			# just above the lanes, clear of the spell's arrow
			global_position = Vector2(right - size.x - 6, top - size.y - 4)
	else:
		var y = centre_y - size.y / 2
		if UITheme.phone_battle:   # wide cards reach this far there: off the attackers, whose Health you need to read
			var back = host.table_parts.get("foe_back")
			if back != null and is_instance_valid(back) and back.size.y >= size.y and host._board_part().back_row_count(host.FOE, host.combat_pairs()) == 0:
				y = back.global_position.y + (back.size.y - size.y) / 2.0   # their empty back row, where it is tall enough (upright)
			else:
				y = max(y, max(a.position.y, b.position.y) + 14.0)
		global_position = Vector2(right - size.x - 6, y)
