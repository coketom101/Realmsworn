extends "res://tests/suite.gd"
# Champion puzzles (src/content/puzzles.gd, tools/puzzle_gen.gd, Battles > Puzzles): every champion has one, every
# stored winning line still wins against the real engine and AI, giving up does not, and the screen and battle flow.
const Puzzles = preload("res://src/content/puzzles.gd")

func _pack_db():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	load("res://src/packs/pack_manager.gd").new("user://test_no_user_packs", "res://content/packs").load_into(d)
	return d

# Answers any choice with its first option and passes until the round (and the puzzle) is over.
func _give_up(d, pz):
	var g = Puzzles.start(d, pz)
	var ai = Puzzles.enemy_ai()
	var guard = 0
	Puzzles.enemy_moves(g, ai)
	while g.phase != "over" and guard < 40:
		guard += 1
		if not g.choices.is_empty() and g.choices[0]["player"] == 0:
			g.apply({"type": "choose", "player": 0, "index": 0})
		elif not g.apply({"type": "pass", "player": 0}):
			break
		Puzzles.enemy_moves(g, ai)
	return g

func test_every_champion_has_a_puzzle_that_wins():
	Puzzles.use_list(null)
	var d = _pack_db()
	var missing = []
	var broken = []
	var easy_out = []
	var ids = d.champions.keys()
	ids.sort()
	for champ in ids:
		var pz = Puzzles.for_champion(champ)
		if pz == null:
			missing.append(champ)
			continue
		if not Puzzles.playable(d, pz):
			broken.append(champ + " (cards missing)")
			continue
		var g = Puzzles.replay(d, pz)
		if not Puzzles.solved(g) or g.error != "":
			broken.append("%s (%s)" % [champ, g.error if g.error != "" else "no win"])
		# giving up at once (pass) must lose: the round ends and the puzzle with it
		var quit = _give_up(d, pz)
		if Puzzles.solved(quit) or quit.phase != "over" or quit.winner != 1:
			easy_out.append(champ)
		if pz.get("steps", []).size() != pz.get("solution", []).size():
			broken.append(champ + " (steps and moves differ)")
	check(missing.is_empty(), "every champion has a puzzle (missing %d: %s; run tools/puzzle_gen.gd -- only=...)" % [missing.size(), missing.slice(0, 8)])
	check(broken.is_empty(), "every puzzle's winning line still wins (%d broken: %s; re-run tools/puzzle_gen.gd for them)" % [broken.size(), broken.slice(0, 8)])
	check(easy_out.is_empty(), "passing loses every puzzle: %s" % [easy_out.slice(0, 8)])
	check(Puzzles.all().size() >= ids.size(), "one puzzle per champion at least")
	completed = true

func test_puzzle_rules_in_the_engine():
	# round_limit: Round End with no winner is a loss; draw_safe: an empty deck draws nothing; hand_exact: no top-up
	var g = Combat.new(db, 3)
	g.setup({"rules": Combat.RULES, "round_limit": 1,
		"player": {"cards": [], "hand": ["base:recruit"], "hand_exact": true, "draw_safe": true, "gems": 3},
		"enemy": {"cards": [], "hand_exact": true, "draw_safe": true}})
	check(g.players[0]["hand"] == ["base:recruit"], "hand_exact keeps the hand as given")
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.round_num == 1 and g.phase == "main" and not g.players[0]["decked"], "an empty deck at Round Start does not lose")
	check(g.players[0]["mana"] == 3, "the puzzle's gems are this round's mana")
	check(g.clone().round_limit == 1, "the limit is copied for the AI's look-ahead")
	g.apply({"type": "pass", "player": 0})
	g.apply({"type": "pass", "player": 1})
	check(g.phase == "over" and g.winner == 1, "the round ran out: the puzzle is lost")
	var free = Combat.new(db, 3)
	free.setup({"rules": Combat.RULES, "player": {"cards": [], "draw_safe": true}, "enemy": {"cards": []}})
	free.apply({"type": "mulligan", "player": 0, "indices": []})
	free.apply({"type": "mulligan", "player": 1, "indices": []})
	check(free.phase == "over" and free.winner == 0, "without draw_safe an empty deck still loses (the enemy decked)")
	completed = true

func test_progress_record():
	var profile = {}
	check(not Puzzles.is_solved(profile, "puzzle_x"), "nothing solved at first")
	Puzzles.note_try(profile, "puzzle_x", false)
	Puzzles.note_try(profile, "puzzle_x", true)
	Puzzles.note_try(profile, "puzzle_x", false)
	check(Puzzles.is_solved(profile, "puzzle_x") and profile["puzzles"]["puzzle_x"]["tries"] == 3, "a win stays solved; tries count")
	check(Puzzles.note_hint(profile, "puzzle_x") == 1, "hints count")
	check(Puzzles.solved_count(profile, [{"id": "puzzle_x"}, {"id": "puzzle_y"}]) == 1, "solved count")
	completed = true

func _ui_puzzle(ui) -> Variant:
	for pz in Puzzles.available(ui.db):
		if str(pz["champion"]).begins_with("base:"):
			return pz
	return null

func test_puzzle_screen_and_battle():
	Puzzles.use_list(null)
	var ui = make_ui(5)
	var pz = _ui_puzzle(ui)
	check(pz != null, "a base champion's puzzle is playable")
	if pz == null:
		completed = true
		return
	ui.profile["puzzles"] = {}   # test profiles are kept between runs
	ui.menus.battles_tab = "puzzles"
	ui.menus.show_battles()
	check(ui.screen_root.find_child("PuzzlePlay_" + pz["id"], true, false) != null, "Battles > Puzzles lists it with PLAY")
	check(ui.menus.puzzles_screen.shown.size() == Puzzles.available(ui.db).size(), "every playable puzzle is listed")
	ui.menus.puzzles_screen.show_kind = "solved"
	ui.menus.show_battles()
	check(ui.menus.puzzles_screen.shown.is_empty(), "the Solved filter is empty on a new profile")
	ui.menus.puzzles_screen.show_kind = ""
	# a lost try: pass at once
	ui.start_puzzle(pz["id"])
	check(ui.screen == "combat" and ui.game.round_num == 1 and ui.game.round_limit == 1, "the puzzle battle starts in Round 1")
	check(ui.screen_root.find_child("PuzzleChip", true, false) != null, "the goal chip is in the top bar")
	check(ui.puzzle_hint() == "Next: %s." % pz["steps"][0], "the hint names the first move")
	ui._do({"type": "pass", "player": 0})
	check(ui.game.phase == "over" and ui.game.winner == 1, "passing loses")
	check(ui._primary()[0] == "TRY AGAIN", "a loss offers TRY AGAIN: %s" % [ui._primary()[0]])
	check(ui._primary()[0] == "TRY AGAIN" and not Puzzles.is_solved(ui.profile, pz["id"]), "a loss offers TRY AGAIN")
	check(int(ui.profile["puzzles"][pz["id"]]["tries"]) == 1, "the try is counted")
	var wins_before = int(ui.profile.get("wins", 0))
	# the winning line
	ui.start_puzzle(pz["id"])
	for a in pz["solution"]:
		if ui.game.phase == "over":
			break
		if a["type"] == "pass" and ui.game.priority != 0:
			continue   # Auto pass already passed here
		ui._do(a)
	check(ui.game.phase == "over" and ui.game.winner == 0, "the stored line wins through the UI")
	check(Puzzles.is_solved(ui.profile, pz["id"]), "the puzzle is marked solved")
	check(int(ui.profile.get("wins", 0)) == wins_before, "puzzles do not count as battle wins")
	var labels = ui.result_actions().map(func(x): return x[0])
	check(labels.has("PUZZLES"), "the result offers the way back to the puzzles")
	completed = true
