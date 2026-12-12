extends "res://tests/suite.gd"
# Game feel round 1 (2026-12-12, thread "Raise game feel to a 10"): redraw sounds wait for their blows
# (BattleSounds.timed), a move waits for the board instead of cutting its animations (main._hold_move), a card you
# can't play says no (refuse_fx.gd) and every button answers a press (press_feel.gd). Timings live in
# tools/feel_probe.gd, which plays real battles in the scene tree.
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const RefuseFx = preload("res://src/ui/refuse_fx.gd")
const PressFeel = preload("res://src/ui/press_feel.gd")

func _at(out, name) -> float:
	for o in out:
		if o[1] == name:
			return float(o[0])
	return -1.0

func test_redraw_sounds_wait_for_their_blows():
	var steps = [{"anim": "lunge", "at": 0.0}, {"anim": "hit", "at": 0.12}, {"anim": "hit", "at": 0.6},
		{"anim": "death", "at": 0.7}, {"anim": "nexus_hit", "at": 0.15}, {"anim": "nexus_hit", "at": 0.9},
		{"anim": "clash", "at": 0.3}, {"anim": "keyword", "at": 0.45}, {"anim": "level_up", "at": 1.1}]
	var out = BattleSounds.timed(["hit", "death", "nexus", "clash", "kw:barrier", "champ_up:base:veyra", "explode", "token"], steps)
	check(is_equal_approx(_at(out, "hit"), 0.12), "the first hit sounds when it lands, not at the redraw")
	check(_at(out, "death") < 0.0, "a death from 0.2 s is left to the blow sounds (never twice)")
	check(is_equal_approx(_at(out, "nexus"), 0.15), "the Nexus boom waits for its first blow")
	check(is_equal_approx(_at(out, "clash"), 0.3), "the clash waits for the two fighters to meet")
	check(is_equal_approx(_at(out, "kw:barrier"), 0.45), "a keyword gained sounds when its pop shows")
	check(is_equal_approx(_at(out, "champ_up:base:veyra"), 1.1), "a champion's level-up sting waits for the flip")
	check(is_equal_approx(_at(out, "explode"), 0.9), "a Nexus destroyed sounds on the last blow")
	check(_at(out, "token") == 0.0, "a sound with nothing to wait for plays at once")
	check(BattleSounds.timed(["hit", "death"], []) == [[0.0, "hit"], [0.0, "death"]], "nothing animated: all at once")
	completed = true

func test_redraw_sounds_still_play_outside_animations():
	# outside the scene tree (and with effects off) nothing is animated, so the redraw's sounds play at once
	var ui = make_ui(31)
	ui._on_confirm_mulligan()
	var bot = AIPlayer.new("midrange")
	var heard_hit = false
	for i in range(400):
		if ui.game.phase == "over":
			break
		ui.sound.played.clear()
		ui._do(bot.choose(ui.game, 0))
		if ui.sound.played.has("hit") or ui.sound.played.has("nexus") or ui.sound.played.has("death"):
			heard_hit = true
			break
	check(heard_hit, "blows are still heard in a battle with no animations")
	check(ui.redraw_sounds.is_empty(), "no redraw sound is left waiting")
	ui.free()
	completed = true

func test_moves_wait_for_the_board_only_in_the_running_game():
	var ui = make_ui(32)
	ui._on_confirm_mulligan()
	ui.fx_end_ms = Time.get_ticks_msec() + 5000
	check(ui.fx_left() == 0.0, "tests never wait for animations (outside the scene tree)")
	check(not ui._hold_move({"type": "pass", "player": 0}), "so a move is never held")
	var before = ui.game.history.size()
	ui._do({"type": "pass", "player": 0})
	check(ui.game.history.size() > before and ui.held_move.is_empty(), "the move runs at once")
	# a held move that finds the battle moved on is dropped
	ui.held_move = {"action": {"type": "pass", "player": 0}, "game": ui.game, "step": -1}
	var n = ui.game.history.size()
	ui._play_held_move()
	check(ui.game.history.size() == n and ui.held_move.is_empty(), "a stale held move does nothing")
	ui.free()
	completed = true

func test_a_card_you_cant_play_says_no():
	check(RefuseFx.words("Not enough mana: Troll costs 5.", true) == "NOT ENOUGH MANA", "mana")
	check(RefuseFx.words("Only spells can be played during combat or while a spell is waiting.", false) == "NOT DURING A FIGHT", "fight")
	check(RefuseFx.words("Your board is full: choose an ally to replace.", false) == "BOARD FULL", "full board")
	check(RefuseFx.words("There is no valid target for Bolt.", false) == "NO TARGET", "no target")
	check(RefuseFx.words("Veyra is already on your board.", false) == "ALREADY IN PLAY", "champion out")
	check(RefuseFx.words("", false) == "CAN'T PLAY THAT NOW", "no reason")
	var ui = make_ui(33)
	ui._on_confirm_mulligan()
	var g = ui.game
	g.players[0]["hand"] = ["base:troll"]
	g.players[0]["mana"] = 0
	g.players[0]["spell_mana"] = 0
	g.phase = "main"
	g.priority = 0
	ui._refresh()
	ui.sound.played.clear()
	ui.use_hand_card(0)
	check(ui.sound.played.has("deny"), "a tap on a card you can't afford buzzes")
	check(ui.message.contains("costs") and ui.message.contains("You have 0"), "and the prompt says what it costs and what you have (UI pass 55: the plate says NOT ENOUGH MANA)")
	ui.sound.played.clear()
	ui.refuse_card(0)
	check(ui.sound.played == ["deny"], "a drag of it says no the same way (aim_layer calls refuse_card)")
	ui.free()
	completed = true

class FakeHost:
	var sound = null
	static func click_sound(text = "") -> String:
		return "back" if str(text).begins_with("BACK") else "click"

func test_every_button_answers_a_press():
	var ui = make_ui(34)
	var host = FakeHost.new()
	host.sound = ui.sound
	var b = Button.new()
	b.text = "BACK"
	PressFeel.hook(b, host)
	PressFeel.hook(b, host)   # hooked once only
	check(b.button_down.get_connections().size() == 1, "one hook per button")
	ui.sound.played.clear()
	b.button_down.emit()
	b.pressed.emit()
	b.button_up.emit()
	check(ui.sound.played == ["back"], "a press that made no sound clicks (its label picks the sound)")
	var loud = Button.new()
	loud.pressed.connect(func(): ui.sound.play("confirm"))
	PressFeel.hook(loud, host)
	ui.sound.played.clear()
	loud.button_down.emit()
	loud.pressed.emit()
	check(ui.sound.played == ["confirm"], "a button with its own sound is not doubled")
	ui.sound.played.clear()
	b.pressed.emit()
	check(ui.sound.played.is_empty(), "pressed by code (no press): no extra sound")
	check(b.scale == Vector2.ONE, "outside the tree the button keeps its size")
	var box = CheckBox.new()
	PressFeel.hook(box, host)
	check(not box.has_meta("press_feel"), "switches keep their own toggle sound")
	b.free()
	loud.free()
	box.free()
	ui.free()
	completed = true

func test_battle_start_warms_the_first_blows():
	const PaintedFx = preload("res://src/ui/vfx/painted_fx.gd")
	var keep_q = PaintedFx.quality
	PaintedFx.quality = "full"
	PaintedFx._built.clear()
	PaintedFx.warm()
	check(not PaintedFx._built_tasks.is_empty() or not PaintedFx._loading.is_empty(), "warming starts work on threads")
	for el in ["impact_burst", "orb_shatter"]:
		check(PaintedFx.texture(el) != null, "%s is ready after warming" % el)
	for kind in PaintedFx.BUILTINS:
		check(PaintedFx.texture(kind) != null, "%s draws" % kind)
	check(PaintedFx._built_tasks.is_empty(), "no worker left waiting once each stand-in was used")
	PaintedFx.quality = "off"
	var before = PaintedFx._loading.size()
	PaintedFx.warm()
	check(PaintedFx._loading.size() == before, "nothing warms with painted effects off")
	PaintedFx.quality = keep_q
	completed = true

func test_the_enemy_waits_for_the_main_action_not_the_after_touches():
	const BattleFx = preload("res://src/ui/battle_fx.gd")
	var plan = [{"anim": "lunge", "at": 0.0}, {"anim": "hit", "at": 0.3}, {"anim": "settle", "at": 0.9}, {"anim": "mana", "at": 1.0}]
	check(BattleFx.core_duration(plan) < BattleFx.duration(plan), "the after-touches make the plan longer")
	check(is_equal_approx(BattleFx.core_duration(plan), BattleFx.duration(plan.slice(0, 2))), "the core is the plan without them")
	check(BattleFx.core_duration([{"anim": "settle", "at": 0.0}]) == 0.0, "a plan of only after-touches has no core")
	var ui = make_ui(32)
	ui.fx_end_ms = Time.get_ticks_msec() + 5000
	ui.fx_core_end_ms = Time.get_ticks_msec() + 1000
	check(ui.enemy_wait() == ui.playback_delay(), "outside the running game the enemy never waits for animations")
	check(ui.ai_hurried == -1, "nothing was fast-forwarded")
	ui._ai_hurry_done(ui.ai_token + 5)
	check(ui.fx_end_ms > Time.get_ticks_msec(), "a stale fast-forward changes nothing")
	ui.free()
	completed = true

func test_a_tap_that_only_picks_never_cuts_the_board():
	var ui = make_ui(32)
	ui._on_confirm_mulligan()
	var renders = ui.render_count
	var ran = []
	ui.sound.played.clear()
	ui.tap_refresh(func(): ran.append(ui.render_count))
	check(ui.render_count > renders, "outside the running game the redraw comes at once")
	check(ran.size() == 1 and ran[0] == ui.render_count, "and what comes after it runs after that redraw")
	check(ui.sound.played == ["click"], "the tap clicks")
	ui.sound.played.clear()
	ui.tap_refresh(Callable(), "")
	check(ui.sound.played.is_empty(), "a quiet tap (the refusal buzzes itself)")
	check(not ui.refresh_held, "nothing waits")
	ui._held_refresh(null)
	check(not ui.refresh_held, "a stale held redraw is dropped")
	ui.free()
	completed = true

func test_screens_crossfade_only_in_the_running_game():
	var ui = make_ui(32)
	check(not ui._crossfades(), "tests and tools keep the old page handling")
	ui.crossfade_live = true
	check(not ui._crossfades(), "outside the scene tree there is nothing to fade")
	var old = ui.screen_root.get_children()
	ui.menus.show_champions()
	check(old.all(func(n): return n.is_queued_for_deletion()), "the old page is freed as before")
	var node: Node = ui   # (tests/test_content.py reads ui.<name> as main.gd members)
	check(node.get_node_or_null("LeavingPage") == null, "no fading copy of it")
	ui.free()
	completed = true

func test_the_round_banner_is_read_before_it_has_faded():
	const BattleFx = preload("res://src/ui/battle_fx.gd")
	var plan = [{"anim": "round", "at": 0.0}, {"anim": "mana", "at": 0.2}]
	check(BattleFx.duration(plan) >= BattleFx.ROUND_BANNER, "the banner plays in full")
	check(is_equal_approx(BattleFx.core_duration(plan), BattleFx.ROUND_READ), "the enemy waits only until it has been read")
	var with_cast = plan + [{"anim": "cast", "at": 0.5}]
	check(BattleFx.core_duration(with_cast) == BattleFx.duration([with_cast[2]]), "a longer main action still counts in full")
	completed = true
