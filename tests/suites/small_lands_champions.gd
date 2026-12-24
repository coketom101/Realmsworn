extends "res://tests/suite.gd"
# The ten champions of the eight small lands in play (tools/champions63/dominy.py .. berengar.py, 2026-12-22): every
# one fights with its real starting deck and gets its own rule going, a few cards whose text promises something easy
# to get wrong, and what the battle screen shows of the new rules (src/ui/small_lands_ui.gd).
const Heroics = preload("res://src/engine/heroics.gd")
const SmallLands = preload("res://src/engine/small_lands.gd")
const SmallLandsUI = preload("res://src/ui/small_lands_ui.gd")
const BoardHistory = preload("res://src/ui/board_history.gd")
const X = "expansion1:"

# What each champion's play counts (its level-ups read it).
const COUNTS = {"dominy": "tumbles", "gudrun": "guard_breaks", "cosimo": "bribes", "eirlys": "thrones_changed", "osbert": "rewrites",
	"maddoc": "climbs", "berengar": "nexus_blows"}
const LANDS = ["Cinderforge", "Gallowmere", "Greywall", "Mirelight Fens", "Oakhallow", "Thornhollow", "Varrow Marches", "Veilspire"]

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game(side = {}, foe = {}, first_seed = 7):
	var d = bdb()
	var gm = Combat.new(d, first_seed)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var mine = side.duplicate(true)
	if not mine.has("deck"):
		mine["cards"] = filler
	var theirs = foe.duplicate(true)
	if not theirs.has("deck"):
		theirs["cards"] = filler
	gm.setup({"rules": Combat.RULES, "player": mine, "enemy": theirs})
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	return gm

func rich(gm):
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func play(gm, id):
	gm.players[0]["hand"].append(id)
	gm.priority = 0
	var ok = gm.apply({"type": "play", "player": 0, "index": gm.players[0]["hand"].size() - 1, "target": -1})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func test_every_champion_gets_its_rule_going():
	var d = bdb()
	for name in ["dominy", "averil", "gudrun", "cosimo", "eirlys", "osbert", "maddoc", "mudge", "wendell", "berengar"]:
		check(d.champions.has(X + "champ_" + name) and LANDS.has(d.champions[X + "champ_" + name]["region"]), "%s lives in a small land" % name)
		var levelled = 0
		var most = 0
		for first_seed in [3, 11, 29]:
			var side = {"deck": X + "starter_" + name, "chains": Heroics.chains(), "nexus": 60}
			side["ultimate"] = Heroics.ultimate_of_deck(d, side)
			var gm = game(side, {"deck": "base:starter_orla", "nexus": 60}, first_seed)
			var bots = [AIPlayer.new("", "normal"), AIPlayer.new("", "normal")]
			for step in range(500):
				if gm.phase == "over" or gm.round_num > 9:
					break
				var act = bots[gm.priority].choose(gm, gm.priority)
				if not gm.apply(act):
					check(false, "%s, seed %d: %s is refused: %s" % [name, first_seed, act, gm.error])
					break
			most = max(most, int(gm.players[0]["counters"].get(COUNTS.get(name, "champion_levelups"), 0)))
			levelled += int(gm.players[0]["counters"].get("champion_levelups", 0))
		check(most >= 2, "%s's own count moves in real battles: %d" % [name, most])
		check(levelled >= 1, "%s levels up in one of three battles" % name)
	completed = true

func test_cards_do_what_they_say():
	var gm = rich(game({"purse": 40}))
	for i in range(3):
		runner.put(gm, 1, "base:recruit")
	check(play(gm, X + "the_grand_jury"), "the Grand Jury can be played: %s" % gm.error)
	check(gm.players[1]["board"].size() == 1, "its bribe kills the two strongest enemies: %d left" % gm.players[1]["board"].size())
	check(int(gm.players[0]["purse"]) == 28, "for 12 gold: %d" % gm.players[0]["purse"])

	gm = rich(game())
	var before = gm.players[0]["deck"].size()
	play(gm, X + "mudlark")
	var lark = gm.players[0]["board"].back()
	var was = gm.power_of(lark)
	play(gm, X + "reed_wader")
	check(gm.players[0]["deck"].size() == before + 2, "Reed Wader shuffles two Dollops in")
	check(gm.power_of(lark) == was + 2, "and Mudlark counts each of them: +%d" % (gm.power_of(lark) - was))

	gm = rich(game({"ultimate": Heroics.ultimate_for({"playstyle": "combo", "region": "Cinderforge", "card": X + "averil"})}))
	play(gm, X + "averil")
	check(int(gm.players[0]["ult"]["toll"]) == 4, "Averil's Ultimate comes back for 4 health")
	gm.players[0]["ult"]["points"] = gm.players[0]["ult"]["need"]
	gm.priority = 0
	check(gm.apply({"type": "ultimate", "player": 0}), "it goes off: %s" % gm.error)
	check(gm.players[0]["board"].any(func(u): return u["card"] == X + "averil_2"), "and she levels up with it")
	check(not gm.players[0]["ult"]["used"], "it can be used again")

	gm = rich(game())
	play(gm, X + "wendell")
	gm.players[0]["counters"]["rage"] = 1
	check(gm.players[0]["board"].any(func(u): return u["card"] == X + "wendell"), "Wendell starts gentle")
	play(gm, X + "bean_pole")
	check(gm.players[0]["board"].any(func(u): return u["card"] == X + "wendell_2"), "a second Temper and he goes")
	for i in range(4):
		if gm.round_num > 1:
			break
		gm.apply({"type": "pass", "player": gm.priority})
	check(gm.players[0]["board"].any(func(u): return u["card"] == X + "wendell"), "at Round End he is gentle again")
	completed = true

func test_every_small_land_has_its_own_ultimate():
	var twists = Heroics.data()["twists"]
	var words = {}
	for land in LANDS:
		check(twists.has(land), "%s has its twist" % land)
		words[str(twists.get(land, {}).get("text", ""))] = true
		check(str(twists.get(land, {}).get("text", "")).begins_with("Heal your Nexus 5."), "%s keeps the healing it had" % land)
	check(words.size() == LANDS.size(), "no two read alike")
	completed = true

func test_the_table_says_what_happened():
	var named = func(id): return "Slate Runner" if id == X + "slate_runner" else "?"
	var events = [{"t": "tumble", "p": 0, "card": X + "slate_runner"}, {"t": "tumble", "p": 0, "card": X + "slate_runner"},
		{"t": "bribe", "p": 0, "gold": 6}, {"t": "throne", "p": 1, "seat": 1, "why": "moved"}, {"t": "keep", "p": 0, "power": 3},
		{"t": "keep", "p": 0, "power": 5}, {"t": "climb", "p": 0, "card": "x", "left": 3}, {"t": "rewrite", "p": 1, "index": 0, "card": X + "slate_runner"}]
	var steps = SmallLandsUI.steps(events, [])
	check(steps.size() == 5, "each kind says it once a side: %d" % steps.size())
	check(steps.any(func(s): return s["text"] == "Nexus Power 5"), "with the newest number")
	check(SmallLandsUI.steps([{"t": "play", "p": 0}], []).is_empty(), "other events stay as they are")
	var hidden = SmallLandsUI.note(events[7], named)
	check(hidden["card"] == "" and not "Slate" in hidden["text"], "a rewritten enemy card stays hidden")
	var log_lines = BoardHistory.entries(bdb(), {}, {"round": 2, "units": {}}, events)
	check(log_lines.any(func(e): return BoardHistory.line(e) == "You tumbled Slate Runner into play"), "the History names the Domino")
	check(log_lines.any(func(e): return BoardHistory.line(e) == "Enemy moved to the Glass Throne"), "and the throne")
	completed = true

func test_the_battle_screen_shows_the_rules():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	check(ui.screen_root.find_child("ThroneBadge0", true, false) == null and ui.screen_root.find_child("BribeChip", true, false) == null,
		"an ordinary battle shows none of it")
	SmallLands.second_throne(ui.game, 0, 50)
	SmallLands.arm_nexus(ui.game, 0, 3, "")
	ui._refresh()
	var badge = ui.screen_root.find_child("ThroneBadge0", true, false)
	check(badge != null and badge.number > 0, "the second throne's health is on your painting")
	var keep = ui.screen_root.find_child("KeepBadge*", true, false)
	check(keep != null and keep.number == 3, "and the Power of a Nexus that fights")
	check(ui.screen_root.find_child("ThroneChip", true, false) != null, "with the chip to change thrones")
	completed = true

func test_the_screen_keeps_up_with_every_champion():
	var ui = runner.make_ui(5)
	ui.reload_content()
	for name in ["dominy", "averil", "gudrun", "cosimo", "eirlys", "osbert", "maddoc", "mudge", "wendell", "berengar"]:
		var side = {"deck": X + "starter_" + name, "chains": Heroics.chains()}
		if not ui.db.decks.has(side["deck"]):
			check(false, "%s's deck is in the game" % name)
			continue
		side["ultimate"] = Heroics.ultimate_of_deck(ui.db, side)
		ui.start_config({"rules": Combat.RULES, "name": "Trial", "hotseat": true, "player": side, "enemy": {"deck": "base:starter_orla"}}, 11)
		var bot = AIPlayer.new("", "normal")
		var steps = 0
		while ui.game.phase != "over" and steps < 40:
			steps += 1
			var p = ui.game.priority if ui.game.phase != "mulligan" else (0 if not ui.game.players[0]["mulligan_done"] else 1)
			ui._do(bot.choose(ui.game, p))
			if ui.game.error != "":
				check(false, "%s: %s" % [name, ui.game.error])
				break
		check(steps >= 5 and ui.last_fx_plan is Array, "%s plays on the real battle screen: %d moves" % [name, steps])
	completed = true

# His signature relic used to draw into a full hand: the cards burned, and with six stars his deck was gone by round 3.
func test_osberts_relic_stops_at_a_full_hand():
	var gm = rich(game())
	gm.players[0]["powers"] = [X + "relic_tin_of_honest_red"]
	gm.players[0]["hand"] = ["base:spark", "base:spark"]
	var rewrite = [{"op": "rewrite", "rewrite": "any"}]
	var deck = gm.players[0]["deck"].size()
	gm.Effects.run_list(gm, rewrite, {"player": 0, "source": -1}, 1)
	gm._settle()
	check(gm.players[0]["deck"].size() == deck - 1 and gm.players[0]["hand"].size() == 3, "a Rewrite draws 1: %d in hand" % gm.players[0]["hand"].size())
	while gm.players[0]["hand"].size() < 10:
		gm.players[0]["hand"].append("base:recruit")
	deck = gm.players[0]["deck"].size()
	gm.Effects.run_list(gm, rewrite, {"player": 0, "source": -1}, 1)
	gm._settle()
	check(gm.players[0]["deck"].size() == deck, "a full hand draws none, so nothing burns")
	completed = true
