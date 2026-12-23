extends "res://tests/suite.gd"
# The bug sweep of 23 Dec 2026 (tools/adventure_bot.gd): whole adventures through the real pages with everything on.
const Live = preload("res://tools/live_features.gd")
const ChampionTracker = preload("res://src/ui/champion_tracker.gd")
const BattleScreen = preload("res://src/ui/battle_screen.gd")

# The AI's thinking rolled the battle's own dice for cards with a random amount. That roll is not in the saved moves,
# so a battle that was closed and opened again (or taken back) came out differently.
func test_the_ai_never_rolls_the_battles_dice():
	var g = make_game()
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	var p = g.priority
	db.cards["t:dice"] = {"id": "t:dice", "name": "Loaded Dice", "type": "spell", "speed": "slow", "cost": 1, "keywords": [], "text": "Add 1 to 6 Fortune.",
		"effects": [{"op": "add_counter", "counter": "fortune", "amount": {"random": [1, 6]}}]}
	g.players[p]["hand"] = ["t:dice"]
	g.players[p]["mana"] = 10
	for level in ["easy", "normal", "hard"]:
		var dice = g.rng.state
		var action = AIPlayer.new("midrange", level).choose(g, p)
		check(typeof(action) == TYPE_DICTIONARY and g.rng.state == dice, "%s: choosing leaves the dice alone" % level)
	db.cards.erase("t:dice")
	completed = true

func test_a_battle_the_ai_played_comes_out_the_same_from_its_moves():
	var first = runner.simulate(4242)
	var again = Combat.new(db, 4242)
	again.setup(db.encounters["base:enc_pit"])
	for a in first.history:
		again.apply(a)
	check(again.rng.state == first.rng.state and again.players[0]["nexus"] == first.players[0]["nexus"] and again.winner == first.winner, "same dice, same end")
	completed = true

# "WATCH AGAIN" pressed just before the won battle goes on by itself: both ran, and the replay came up over the map.
func test_a_won_battle_waits_for_its_replay():
	var ui = make_ui(77)
	ui.run = runner.new_run()
	ui.game.phase = "over"
	ui.game.winner = ui.ME
	ui.instant_replay = RefCounted.new()
	var status = ui.run.state["status"]
	ui._auto_continue(ui.battle_serial)
	check(ui.screen == "combat" and ui.run.state["status"] == status, "the battle stays while the replay runs")
	ui.instant_replay = null
	completed = true

# The question "is this feature new?" at every adventure page failed in the real game only (nothing tested it with the
# explanation cards on).
func test_feature_cards_look_at_a_page_without_an_error():
	var ui = make_ui(78)
	ui.run = runner.new_run()
	ui.feature_cards_live = true
	ui.feature_look("map")
	check(ui._feature_cards != null, "the page was looked at")
	completed = true

func test_the_tools_find_every_feature_switch():
	var ui = make_ui(79)
	var found = Live.switches(ui)
	for n in ["heroics_live", "hunt_live", "missions_live", "night_live", "giants_live", "stories_live"]:
		check(found.has(n), n)
	Live.turn_on(ui, false, ["hunt"])
	check(ui.heroics_live == true and ui.hunt_live == null and ui.ladder_live == false, "all on but the one to skip, and nothing locked")
	completed = true

# Four champions still to level up stood 220 wide in a 160 column and pushed the page past the window's right edge.
func test_the_champion_tracker_fits_its_column():
	check(ChampionTracker.spacing(2, 160) == 4, "two stand as before")
	for n in [2, 3, 4]:
		check(n * ChampionTracker.BADGE_W + (n - 1) * ChampionTracker.spacing(n, 160) <= 160, "%d portraits fit" % n)
	var l = Label.new()
	l.text = "Enemy attack! Drag a unit up to block, or press the button to take it."
	check(BattleScreen.prompt_height(l, 60) > BattleScreen.prompt_height(l, 600), "more lines, more height")
	l.free()
	completed = true

# The board waits for running animations before it is drawn again, so for a moment it still shows a unit that has left.
func test_a_tap_on_a_unit_that_just_left_does_nothing():
	var ui = make_ui(80)
	ui.game.apply({"type": "mulligan", "player": 0, "indices": []})
	ui.game.apply({"type": "mulligan", "player": 1, "indices": []})
	ui.game.priority = ui.ME
	ui.game.players[ui.ME]["attack_token"] = true
	runner.put(ui.game, ui.ME, "base:kael")
	ui._on_unit(9999, ui.ME)
	ui.drop_unit_on(9999, true, -1, -1)
	check(ui.attack_group.is_empty(), "nobody joined the attack")
	completed = true

func test_an_upright_phones_tracker_fits_beside_the_deck():
	var room = BattleScreen.upright_tracker_room(552.0, 158.0)
	for n in [2, 3, 4]:
		var wide = n * ChampionTracker.BADGE_W + (n - 1) * ChampionTracker.spacing(n, room)
		check(wide <= room, "%d portraits are %d wide with %d to stand in" % [n, wide, room])
	completed = true

func test_the_coach_box_stays_above_the_lower_edge():
	const Flow = preload("res://src/ui/tutorial_flow.gd")
	check(Flow.coach_top(390.0, 194.0, 562.0) == 362.0, "three lines of words move it up")
	check(Flow.coach_top(390.0, 120.0, 562.0) == 390.0, "a short one stays where it was")
	completed = true

# The page settles to its real size while the map is still on its way to you: it has to end in the middle of the new
# view (on an upright phone the tutorial's next stop stayed above the map's upper edge).
func test_a_map_that_is_resized_on_its_way_still_ends_on_you():
	const MapPan = preload("res://src/ui/map_pan.gd")
	var pan = MapPan.new()
	pan.view_override = Vector2(500, 900)
	pan.set_content(Control.new(), Vector2(500, 3000))
	pan.open_on(Vector2(250, 1500), Vector2(0, -2000))
	pan.offset = Vector2(0, -1800)   # half way there...
	pan._glide = Tween.new()
	pan.view_override = Vector2(500, 600)   # ...when the page takes its real size
	pan.notification(Control.NOTIFICATION_RESIZED)
	check(pan.offset == pan.home_offset(), "the map sits on you: %s, home is %s" % [pan.offset, pan.home_offset()])
	pan.free()
	completed = true
