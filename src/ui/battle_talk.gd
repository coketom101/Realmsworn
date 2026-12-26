extends RefCounted
# Who says what in a battle, in speech bubbles (written lines, no audio). Split out of battle_screen.gd (2026-12-24);
# `ui` is the running main.gd (ui.boss_bubble is the enemy side's line, ui.hero_bubble yours), `screen` the battle screen.
# - Bosses (2026-12-08): when the battle opens, at half health and at the end; since 2026-12-24 also how your last
#   battle with them ended, and taunts in the fight (src/content/boss_lines.gd).
# - Your champions (2026-12-08): when played and when they level up (src/content/champion_lines.gd).
# - Banter (2026-12-24): champions who meet on the table, and your champion's answer to a boss (src/content/banter.gd).
# A bubble is {"text", "who" (its name), "art" (its face), "from", "until" (msec), "new", "next" (the line after it)}.
const Main = preload("res://src/ui/main.gd")
const Banter = preload("res://src/content/banter.gd")
const BossLines = preload("res://src/content/boss_lines.gd")
const BountyUI = preload("res://src/ui/bounty_ui.gd")
const Faces = preload("res://src/ui/drama/faces.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const TurnTide = preload("res://src/engine/turn_tide.gd")

const BIG_HIT = 0.2       # of your whole Nexus, lost at one go: the boss crows about it
const TAUNT_WAIT = 1200   # msec: a taunt comes once the blow it is about has landed on the screen

var ui
var screen
var _said_here = {"battle": -1, "said": {}}   # what was said in a battle outside a run
var _fresh = []                               # the battle's fx since the last redraw
var _taunt_round = -1

func _init(host, battle):
	ui = host
	screen = battle

# A boss stop's enemy says a line when the battle opens (after the mulligan), when its Nexus first falls to half and
# when the battle ends. A resumed battle does not repeat what was already said.
func _boss_setup():
	ui.battle_boss = ""
	ui.boss_region = ""
	ui.boss_said = {}
	ui.boss_bubble = {}
	ui.hero_bubble = {}
	_taunt_round = -1
	var node = ui.run.current_node() if ui.run != null else null
	var grudge = node != null and (node.has("grudge") or node.has("echo"))   # grudge foes and Echoes talk too
	if node == null or (str(node.get("type", "")) != "boss" and not grudge and not node.get("rival", false)) or ui.run.state.has("guided"):
		return
	ui.battle_boss = ui.battle_name
	ui.boss_region = str(ui.run.adventure().get("region", ""))
	if ui.boss_region == "":
		ui.boss_region = ui._battle_region()
	if not ui.run.state["combat"].get("history", []).is_empty():
		ui.boss_said["intro"] = true
		for m in BossLines.TAUNTS:   # what it has already taunted you with is not kept: it stays quiet
			ui.boss_said[m] = true
	if ui.game.players[ui.FOE].get("half_fired", false):
		ui.boss_said["phase"] = true

func _after_intro():
	ui.intro_node = null
	if ui.screen == "combat" and ui.game != null and boss_moment() == "intro" and not ui.boss_said.has("intro"):
		ui._refresh.call_deferred()

# On a road with one extra per battle (src/adventure/spotlight.gd) people speak only where nothing else is going on.
func _talks_here() -> bool:
	if ui.run == null or not Spotlight.on(ui.run):
		return true
	var fight = ui.run.state.get("fight")
	return Spotlight.talks(ui.run, ui.run.current_node(), typeof(fight) == TYPE_DICTIONARY and fight.has("enemy"))

func _quiet() -> bool:
	return not _talks_here() or TurnTide.goal(ui.game).size() > 0 or ui.watching or ui.profile == null or not bool(Main.SettingsModel.value(ui.profile.get("settings", {}), "speech_bubbles"))

# The moment the boss speaks for now ("" none): the latest of intro, phase and the result.
func boss_moment() -> String:
	if ui.battle_boss == "" or ui.game == null or _quiet():
		return ""
	if ui.game.phase == "over":
		return "defeat" if ui.game.winner == ui.ME else ("win" if ui.game.winner == ui.FOE else "")
	if ui.game.phase == "mulligan":
		return ""
	return "phase" if ui.game.players[ui.FOE].get("half_fired", false) else "intro"

func _speech_bubble(overlay):
	var now = Time.get_ticks_msec()
	var m = boss_moment()
	var waiting = m == "intro" and ui.intro_node != null and is_instance_valid(ui.intro_node) and ui.intro_node.is_inside_tree()
	if waiting:   # the VS intro is still up: the boss speaks once it has gone
		if not ui.intro_node.tree_exited.is_connected(_after_intro):
			ui.intro_node.tree_exited.connect(_after_intro, ui.CONNECT_ONE_SHOT)
	elif m != "" and not ui.boss_said.has(m):
		ui.boss_said[m] = true
		_boss_speaks(m, now)
	_hero_speech(now)
	if m == "intro" or m == "phase":
		_taunt(now)
	if ui._my_choice():
		return   # you are picking a card: nobody talks over it
	var foes = _show_bubble(overlay, ui.boss_bubble, ui.FOE, now, [])
	if ui.game == null or ui.game.winner == -1:   # the result panel is up: your champion's play line would sit under it (UX round 1)
		_show_bubble(overlay, ui.hero_bubble, ui.ME, now, foes)

func _boss_speaks(m, now):
	var line = _grudge_line(m)
	var own = line == ""
	if own:
		line = BossLines.pick(ui.battle_boss, ui.boss_region, BossLines.greeting(ui.profile, ui.battle_boss) if m == "intro" else m, ui.seed_used)
	if m == "intro" and _boss_and_you(line, own, now):
		return
	if line != "":
		ui.boss_bubble = _bubble(line, ui.battle_boss, _boss_face({"win": "happy", "defeat": "hurt"}.get(m, "")), now)

# A grudge foe's line for the moment: it remembers the champion and the power it took ("" at other stops).
func _grudge_line(moment) -> String:
	if _racing():   # so does the road rival (src/adventure/road_rival.gd)
		return Main.RoadRival.line(ui.run, moment, ui.seed_used)
	if not BountyUI.in_battle(ui).is_empty():   # a hunted monster growls (src/progression/bounties.gd)
		return Main.Bounties.speech(ui.run, ui.run.current_node(), moment)
	if not screen._echo().is_empty():
		return Echoes.line(ui.db, screen._echo(), moment, str(ui.run.state.get("champion_id", "")), ui.seed_used)
	var held = screen._grudge()
	if held.is_empty():
		return ""
	return Grudges.line(ui.db, held, moment, str(ui.run.state.get("champion_id", "")), ui.seed_used)

func _racing() -> bool:
	return ui.run != null and str(ui.run.state.get("node", "")) == Main.RoadRival.ID

# A boss that lives on the map, not a foe of another kind that stands at the stop.
func _true_boss() -> bool:
	return ui.battle_boss != "" and not _racing() and BountyUI.in_battle(ui).is_empty() and screen._echo().is_empty() and screen._grudge().is_empty()

# Called once a battle is over: a boss greets you by how it ended the next time (BossLines.greeting).
func remember_boss():
	if _true_boss() and ui.game.winner != -1:
		BossLines.remember(ui.profile, ui.battle_boss, ui.game.winner == ui.ME)
		ui.save_profile()

# ---------- banter ----------
# What was said already: kept with the run, so no line comes twice in one adventure.
func _said() -> Dictionary:
	if ui.run != null:
		if typeof(ui.run.state.get("banter")) != TYPE_DICTIONARY:
			ui.run.state["banter"] = {}
		return ui.run.state["banter"]
	if _said_here["battle"] != ui.battle_serial:
		_said_here = {"battle": ui.battle_serial, "said": {}}
	return _said_here["said"]

# The boss opens with `line` and your champion has an answer. A boss that is a champion yours knows has words of its
# own with it instead (`own`: not a foe that already speaks of what it did to you). False when nobody answers.
func _boss_and_you(line, own, now) -> bool:
	var me = str(ui.run.state.get("champion_id", "")) if ui.run != null else ""
	if Banter.words(me).is_empty() or not BountyUI.in_battle(ui).is_empty():
		return false
	var foe = Banter.champion_of(ui.db, screen.hero_face(ui.FOE))
	if (own or _racing()) and foe != "" and ui.battle_boss.contains(Banter.call_name(foe)):
		var words = Banter.bond(me, ui.ME, foe, ui.FOE, _said())
		if not words.is_empty():
			_exchange(words, now)
			return true
	var back = Banter.retort(me, _said(), ui.run.is_final_boss(ui.run.current_node()))
	if line == "" or back.is_empty():
		return false
	_said()[back["key"]] = true
	ui.boss_bubble = _bubble(line, ui.battle_boss, screen.hero_art(ui.FOE), now)
	ui.hero_bubble = _champion_bubble(me, back["text"], now + _read_time(line))
	return true

# Two champions talk: enemies each from their own Nexus, the answer while the first line still stands; allies one after
# the other from yours.
func _exchange(words: Dictionary, now):
	Banter.note(_said(), words)
	var at = now
	var before = {}
	for l in words["lines"]:
		var b = _champion_bubble(str(l["who"]), str(l["text"]), at)
		if not before.is_empty() and int(l["side"]) == int(words["lines"][0]["side"]):
			before["until"] = at
			before["next"] = b
		elif int(l["side"]) == ui.ME:
			ui.hero_bubble = b
		else:
			ui.boss_bubble = b
		at += _read_time(b["text"])
		before = b

# How long a line needs before the next one may begin.
static func _read_time(line: String) -> int:
	return clampi(1300 + line.length() * 38, 2200, 4200)

static func _bubble(line, who, art, from) -> Dictionary:
	return {"text": line, "who": who, "art": art, "from": from, "until": from + Main.BUBBLE_MS, "new": true}

func _champion_bubble(id, line, from) -> Dictionary:
	var c = ui.db.champions.get(id, {})
	var card = ui.db.base_of(str(c.get("card", "")))
	return _bubble(line, str(ui.db.cards.get(card, {}).get("name", Banter.call_name(id))), ui.db.art_file(card), from)

# Is this side still talking (or about to)?
static func _busy(bubble: Dictionary, now) -> bool:
	return not bubble.is_empty() and (now < int(bubble["until"]) or _busy(bubble.get("next", {}), now))

func _champions_on(side) -> Array:
	var out = []
	for u in ui.game.players[side]["board"]:
		var id = Banter.champion_of(ui.db, u["card"])
		if id != "" and not out.has(id):
			out.append(id)
	return out

# Champion `card` was played on `side`: does it have words with one that is already there?
func _arrives(card, side, now) -> bool:
	if ui.tutorial != null or (ui.run != null and ui.run.state.has("guided")) or _busy(ui.boss_bubble, now) or _busy(ui.hero_bubble, now):
		return false
	var id = Banter.champion_of(ui.db, card)
	if id == "":
		return false
	var mates = _champions_on(side).filter(func(c): return c != id)
	# (the enemy's own talk among themselves stays theirs: only what is said to you is heard)
	var words = Banter.on_arrival(id, side, mates if side == ui.ME else [], _champions_on(1 - side), _said(), ui.seed_used)
	if words.is_empty():
		return false
	_exchange(words, now)
	return true

# Your champion speaks (2026-12-08, Thomas): a line when you play its card and when it levels up, read from the
# battle's fx (new entries only: a resumed or rebuilt battle stays quiet about what already happened).
func _hero_speech(now):
	_fresh = []
	if ui.game == null:
		return
	if not is_same(ui.hero_game, ui.game):
		ui.hero_game = ui.game
		ui.hero_fx_seen = ui.game.fx.size()
		return
	_fresh = ui.game.fx.slice(ui.hero_fx_seen).filter(func(e): return e is Dictionary)
	ui.hero_fx_seen = ui.game.fx.size()
	if _quiet():
		return
	for e in _fresh:
		var side = int(e.get("p", -1))
		var t = str(e.get("t", ""))
		if side < 0 or (t != "play" and t != "level_up"):
			continue
		var card = str(e.get("card", ""))
		if t == "play" and ui.game.winner == -1 and not Recruits.is_recruit_card(card) and _arrives(card, side, now):
			continue
		if side != ui.ME:
			continue
		if t == "play" and Recruits.is_recruit_card(card):   # an elite that joined you (src/adventure/recruits.gd)
			ui.hero_bubble = _bubble(Recruits.line(Recruits.CALLS, card + str(ui.seed_used)),
				str(ui.db.cards.get(Main.CardDB.strip_mods(card), {}).get("name", "")), ui.db.art_file(card), now)
			continue
		var info = Main.ChampionLines.entry(ui.db, card)
		if info.is_empty():
			continue
		var final_form = t == "level_up" and Main.CardDB.level_forms(ui.db.cards.get(Main.CardDB.base_of(card), {})).is_empty()
		var line = Main.ChampionLines.line(ui.db, card, "play" if t == "play" else "level", final_form)
		if line != "":
			if int(ui.boss_bubble.get("from", 0)) > now:
				ui.boss_bubble = {}   # an answer still to come: the talk was cut short
			ui.hero_bubble = _bubble(line, str(info.get("name", "")), Faces.files(ui.db.base_of(card)).get("happy", ui.db.art_file(card)), now)

# ---------- taunts ----------
# A boss crows about what has just happened on the table: each kind once a battle, one a round, never over other talk.
func _taunt(now):
	if ui.fx_before.is_empty() or not is_same(ui.fx_game, ui.game) or not BountyUI.in_battle(ui).is_empty():
		return
	var about = _taunt_about()
	if about.is_empty() or ui.boss_said.has(about["moment"]) or _taunt_round == ui.game.round_num or _busy(ui.boss_bubble, now):
		return
	# a foe that stands in for the boss (a rival, an Echo, a grudge) has no taunts of its own: it takes the common ones
	var line = BossLines.taunt(ui.battle_boss if _true_boss() else "", ui.boss_region if _true_boss() else "", about["moment"], about["you"], ui.seed_used)
	if line == "":
		return
	ui.boss_said[about["moment"]] = true
	_taunt_round = ui.game.round_num
	ui.boss_bubble = _bubble(line, ui.battle_boss, _boss_face("worried" if about["moment"] == "guard" else "happy"), now + TAUNT_WAIT)

# The foe's painted face for what it says (src/ui/drama/faces.gd), else its painting.
func _boss_face(mood: String) -> String:
	var art = screen.hero_art(ui.FOE)
	return Faces.files(screen.hero_face(ui.FOE)).get(mood, art) if art == ui.db.art_file(screen.hero_face(ui.FOE)) else art

func _taunt_about() -> Dictionary:
	if _fresh.any(func(e): return e.get("t", "") == "guard_break" and int(e.get("p", -1)) == ui.FOE):
		return {"moment": "guard", "you": ""}
	var there = {}
	for p in range(2):
		for u in ui.game.players[p]["board"]:
			there[u["uid"]] = true
	for uid in ui.fx_before.get("units", {}):
		var was = ui.fx_before["units"][uid]
		if int(was["side"]) != ui.ME or not was["champ"] or there.has(uid):
			continue
		if _fresh.any(func(e): return ["gone", "capture", "turn"].has(e.get("t", "")) and e.get("uid", -1) == uid):
			continue   # it left the board, but it did not fall
		var name = Banter.call_name(Banter.champion_of(ui.db, str(was["card"])))
		return {"moment": "fell", "you": name if name != "" else str(ui.db.cards.get(ui.db.base_of(str(was["card"])), {}).get("name", "your champion"))}
	var lost = int(ui.fx_before["nexus"][ui.ME]) - int(ui.game.players[ui.ME]["nexus"])
	if lost >= BIG_HIT * int(ui.game.players[ui.ME].get("max_nexus", 1)):
		return {"moment": "hit", "you": ""}
	return {}

# ---------- on the screen ----------
# One side's lines beside its Nexus, rebuilt on every redraw with the time they have left; they step round what is on
# the table and round the `others` (the other side's bubbles).
func _show_bubble(overlay, bubble: Dictionary, side: int, now, others: Array) -> Array:
	var out = []
	while not bubble.is_empty():
		if now < int(bubble["until"]):
			out.append(_place(overlay, bubble, side, now, others))
		bubble = bubble.get("next", {})
	return out

func _place(overlay, bubble: Dictionary, side: int, now, others: Array):
	var from = int(bubble.get("from", now))
	var b = Main.SpeechBubble.new().setup(str(bubble.get("who", "")), str(bubble["text"]), false,
		float(int(bubble["until"]) - max(now, from)) / 1000.0, (bool(bubble["new"]) or from > now) and ui.effects_level() != "off",
		str(bubble.get("art", "")), max(0.0, float(from - now) / 1000.0))
	b.name = "SpeechBubble" if side == ui.FOE else "HeroBubble"
	bubble["new"] = false
	b.position = Vector2(110, 290 if side == ui.FOE else 400)   # beside the Nexus; follow() keeps it there once laid out
	var orb = ui.nexus_widgets[side] if ui.nexus_widgets.size() > side else null
	if orb != null and is_instance_valid(orb):
		b.follow(orb)
		b.avoid.append_array(others)
		for w in ui.unit_widgets.values():   # the slot a unit stands in, which stays put while the unit lands or lunges
			b.avoid.append(w.get_parent() if w.get_parent() is Control else w)
		b.avoid.append_array(ui.hand_widgets)
		for row in ui.lane_rows:   # the lane's hint
			b.avoid.append_array(row.get_children().filter(func(c): return c is Label))
		if ui.table_parts.has("line"):
			b.avoid.append(ui.table_parts["line"].round_rect)
			b.half = func():
				var line = ui.table_parts.get("line")
				var y = line.get_global_rect().get_center().y if is_instance_valid(line) else 0.0
				var h = b.get_viewport_rect().size.y
				return [0.0, y] if side == ui.FOE and y > 0.0 else [y, h]
		b.avoid.append_array([ui.monster_widget, ui.mission_widget, ui.plan_widget, ui.pass_ring_widget, ui.prompt_label])
		b.avoid.append_array(ui.ult_widgets + ui.mana_widgets + ui.token_widgets)
		if ui.game.phase == "mulligan" and ui.table_parts.has("line"):   # the opening hand's title, its cards' buttons and the line under them
			for n in ["MulliganHeading", "MulliganFirst", "Swap*"]:
				b.avoid.append_array(ui.table_parts["line"].get_parent().find_children(n, "Control", true, false))
		if ui.giant_widgets.has("row"):   # the row itself is as big as the screen
			b.avoid.append_array(ui.giant_widgets["row"].plates)
		var bar = ui.battle_bar
		if bar != null and is_instance_valid(bar):
			b.avoid.append_array(bar.find_children("*", "Button", true, false))
		for pile in ui.deck_piles:
			if pile != null and is_instance_valid(pile):
				b.avoid.append(pile.get_parent())
		b.panel = ui.hero_widgets[side] if ui.hero_widgets.size() > side else null
	overlay.add_child(b)
	return b
