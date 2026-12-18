extends "res://tests/suite.gd"
# B. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ranching level-ups (level_paths)
const Effects = preload("res://src/engine/effects.gd")
const Validator = preload("res://src/content/validator.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const CardView = preload("res://src/ui/card_view.gd")

func test_level_paths_first_met_wins():
	# Corvin: 4 enemies dying (the Ferryman) comes before 4 allies dying (Lord of the Fen).
	var g = make_game()
	var c = runner.put(g, 0, "base:corvin")
	g.players[0]["counters"]["allies_died"] = 3
	g.players[0]["counters"]["enemies_died"] = 4
	g._settle()
	check(g.choices.is_empty(), "one finished path: no choice")
	check(c["card"] == "base:corvin_ferryman", "Corvin becomes the Ferryman: " + c["card"])
	check(g.players[0]["paths"] == ["ferryman"] and c["paths"] == ["ferryman"], "the path taken is recorded")
	var lv = g.fx.filter(func(e): return e.get("t") == "level_up")
	check(lv.size() == 1 and lv[0]["from"] == "base:corvin" and lv[0]["path"] == "ferryman", "fx entry names the old card and the path")
	var g2 = make_game()
	var c2 = runner.put(g2, 0, "base:corvin")
	g2.players[0]["counters"]["allies_died"] = 4
	g2._settle()
	check(c2["card"] == "base:corvin_2" and g2.players[0]["paths"] == ["fen_lord"], "4 allies died first: Lord of the Fen")
	# Progress shows every path; the closest one leads.
	var g3 = make_game()
	g3.players[0]["counters"]["allies_died"] = 1
	g3.players[0]["counters"]["enemies_died"] = 3
	var pr = g3.level_progress(0, "base:corvin")
	check(pr["paths"].size() == 2 and pr["path"] == "ferryman" and pr["value"] == 3 and pr["needed"] == 4, "progress: " + str(pr))
	var text = CardView.details(g3, 0, "base:corvin")
	check(text.contains("Lord of the Fen: 1 / 4") and text.contains("The Ferryman: 3 / 4"), "card details list both paths")
	check(CardView.card_info(db, "base:corvin").contains("Corvin, the Ferryman"), "card info shows each path's form")
	completed = true

func test_level_paths_player_choice():
	var g = make_game()
	var k = runner.put(g, 0, "base:kael")
	k["kills"] = 2
	g._settle()
	check(k["card"] == "base:kael" and g.choices.size() == 1, "both Kael paths finish together: a choice waits")
	var ch = g.choices[0]
	check(ch["kind"] == "path" and ch["options"] == ["base:kael_2", "base:kael_warlord"] and ch["paths"] == ["apex", "warlord"], "options: " + str(ch["options"]))
	check(g.priority == 0, "the owner gets priority to choose")
	check(not g.apply({"type": "pass", "player": 0}), "nothing else while the choice waits")
	check(g.legal_actions(0).size() == 2, "two legal choose actions")
	g._settle()
	check(g.choices.size() == 1, "settling again does not ask twice")
	check(g.apply({"type": "choose", "player": 0, "index": 1}), "pick the Warlord")
	check(k["card"] == "base:kael_warlord" and g.players[0]["paths"] == ["warlord"], "Kael became the Pit Warlord")
	check(not k.has("path_pending") and g.choices.is_empty(), "choice closed")
	# The Warlord's Round Start buff reaches the others.
	var ally = runner.put(g, 0, "base:recruit")
	var before = g.power_of(ally)
	runner.end_round(g)
	check(g.power_of(ally) == before + 1, "Warlord: other allies +1|+0 at Round Start")
	# A champion that leaves the board while the choice waits: the choice resolves harmlessly.
	var g2 = make_game()
	var k2 = runner.put(g2, 0, "base:kael")
	k2["kills"] = 2
	g2._settle()
	g2.players[0]["board"].erase(k2)
	check(g2.apply({"type": "choose", "player": 0, "index": 0}) and g2.players[0]["paths"].is_empty() and g2.error == "", "gone champion: no level-up, no error")
	# The enemy's champion: the choice goes to its owner, then priority comes back.
	var g3 = make_game()
	var k3 = runner.put(g3, 1, "base:kael")
	k3["kills"] = 2
	g3._settle()
	check(g3.priority == 1 and g3.choices[0]["player"] == 1, "the enemy chooses for its own champion")
	check(g3.apply(AIPlayer.new("aggressive").choose(g3, 1)), "AI answers the path choice")
	check(g3.priority == 0 and k3["card"] != "base:kael", "priority returns after the choice: " + k3["card"])
	completed = true

func test_level_paths_chain_and_constellation_gate():
	# Rhoswen: one form, then a branch. Without her 3-star power only Dawnwarden is open.
	var g = make_game()
	var r = runner.put(g, 0, "base:rhoswen")
	g.players[0]["counters"]["blocks"] = 3
	g.players[0]["counters"]["allies_survived_damage"] = 9
	g._settle()
	check(r["card"] == "base:rhoswen_2", "first step: the Unfallen")
	check(g.level_progress(0, "base:rhoswen_2")["paths"].size() == 1, "Lantern Saint path is closed without the 3-star power")
	g.players[0]["counters"]["blocks"] = 7
	g._settle()
	check(r["card"] == "base:rhoswen_dawn", "7 blocks: Dawnwarden")
	# With the 3-star power the Lantern Saint path opens.
	var g2 = make_game(["base:star_rhoswen_3"])
	var r2 = runner.put(g2, 0, "base:rhoswen")
	g2.players[0]["counters"]["blocks"] = 3
	g2.players[0]["counters"]["allies_survived_damage"] = 5
	g2._settle()
	check(r2["card"] == "base:rhoswen_saint", "chain climbs two forms in one settle: " + r2["card"])
	check(g2.players[0]["paths"] == ["lantern_saint"], "path recorded")
	# Both open paths finished at once: the player chooses.
	var g3 = make_game(["base:star_rhoswen_3"])
	var r3 = runner.put(g3, 0, "base:rhoswen_2")
	g3.players[0]["counters"]["blocks"] = 7
	g3.players[0]["counters"]["allies_survived_damage"] = 5
	g3._settle()
	check(g3.choices.size() == 1 and g3.choices[0]["paths"] == ["dawnwarden", "lantern_saint"], "two finished paths: choice")
	# Path conditions (effect-engine conditions) can also close a path.
	var c = db.cards["base:rhoswen_2"].duplicate(true)
	c["level_paths"][0]["conditions"] = [{"type": "round_at_least", "value": 5}]
	check(not g3.path_open(0, c["level_paths"][0], r3), "condition closes the path in round 1")
	completed = true

func test_level_paths_star_power_hook():
	# Condition took_path: which path a champion levelled along (Corvin's old 6-star used it; the overhaul star
	# rewrite, tools/star_rewrite.py, replaced that star, so this checks the condition on its own).
	var g = make_game()
	runner.put(g, 0, "base:corvin")
	g.players[0]["counters"]["enemies_died"] = 4
	g._settle()
	check(Effects.condition(g, {"type": "took_path", "path": "ferryman"}, {"player": 0}), "took_path holds")
	check(not Effects.condition(g, {"type": "took_path", "path": "fen_lord"}, {"player": 0}), "other path does not")
	var g2 = make_game()
	runner.put(g2, 0, "base:corvin")
	g2.players[0]["counters"]["allies_died"] = 4
	g2._settle()
	check(Effects.condition(g2, {"type": "took_path", "path": "fen_lord"}, {"player": 0}), "took the Lord of the Fen path")
	completed = true

func test_level_paths_ai_and_clone():
	var g = make_game()
	var k = runner.put(g, 0, "base:kael")
	k["kills"] = 2
	g._settle()
	var brute = AIPlayer.new("aggressive")
	var wall = AIPlayer.new("defensive")
	check(brute.path_score(g, "base:kael_2") > 0 and wall.path_score(g, "base:kael_warlord") > wall.path_score(g, "base:kael_2"), "defensive AI prefers the tougher Warlord")
	var hard = AIPlayer.new("midrange", "hard")
	var a = hard.choose(g, 0)
	check(a["type"] == "choose" and hard.lookahead_runs == 2, "hard AI tries each path on a copy")
	check(g.choices.size() == 1 and k["card"] == "base:kael", "the copies leave the real battle alone")
	var s = g.clone()
	check(s.choices[0]["paths"] == ["apex", "warlord"] and s.apply({"type": "choose", "player": 0, "index": 0}), "a copy keeps the pending path choice")
	check(g.apply(a), "the chosen action is legal")
	# Kael against Kael, bots on both sides: games finish with no engine error.
	for seed_value in range(1, 9):
		var gm = Combat.new(db, seed_value)
		gm.setup({"player": {"deck": "base:starter_kael"}, "enemy": {"deck": "base:starter_corvin"}})
		var bots = [AIPlayer.new("aggressive", "hard" if seed_value % 2 == 0 else "normal"), AIPlayer.new("defensive")]
		var steps = 0
		while gm.phase != "over" and steps < 3000 and gm.error == "":
			steps += 1
			var p = gm.priority
			if gm.phase == "mulligan":
				p = 0 if not gm.players[0]["mulligan_done"] else 1
			if not gm.apply(bots[p].choose(gm, p)):
				break
		check(gm.phase == "over" and gm.error == "", "seed %d: Kael vs Corvin finishes" % seed_value)
	completed = true

func test_level_paths_items_sandbox_and_rules():
	# Items carry over to every path's form.
	var crest = "base:kael@base:item_champions_crest"
	check(db.materialize(crest), "Kael with an item")
	var paths = db.cards[crest]["level_paths"]
	check(paths[0]["into"] == "base:kael_2@base:item_champions_crest" and paths[1]["into"] == "base:kael_warlord@base:item_champions_crest", "each path keeps the item")
	check(db.cards["base:kael"]["level_paths"][0]["into"] == "base:kael_2", "the base card is unchanged")
	check(CardDB.level_forms(db.cards["base:kael"]) == ["base:kael_2", "base:kael_warlord"], "level_forms lists both")
	# Sandbox level-up can name a path.
	var g = make_game()
	g.sandbox = true
	var k = runner.put(g, 0, "base:kael")
	check(g.apply({"type": "sandbox", "player": 0, "op": "level_up", "path": "warlord"}), "sandbox level-up along a named path")
	check(k["card"] == "base:kael_warlord", "sandbox: Warlord")
	# The validator checks paths.
	var v = Validator.new(db)
	var c = db.cards["base:corvin"].duplicate(true)
	c["id"] = "custom:c"
	check(v.validate("cards", c).is_empty(), "branching champion passes")
	c["level_up"] = {"counter": "blocks", "at_least": 1, "into": "base:corvin_2"}
	check(v.validate("cards", c).any(func(e): return e.contains("not both")), "level_up and level_paths together refused")
	c.erase("level_up")
	c["level_paths"][1]["id"] = "fen_lord"
	check(v.validate("cards", c).any(func(e): return e.contains("twice")), "duplicate path id refused")
	c["level_paths"][1]["id"] = "ferryman"
	c["level_paths"][1]["requires_power"] = "base:no_such_power"
	check(v.validate("cards", c).any(func(e): return e.contains("unknown power")), "unknown power refused")
	c["level_paths"][1].erase("requires_power")
	c["level_paths"][1]["conditions"] = [{"type": "took_path"}]
	check(not v.validate("cards", c).is_empty(), "took_path needs a path")
	c["level_paths"][1]["conditions"] = [{"type": "took_path", "path": "fen_lord"}]
	check(v.validate("cards", c).is_empty(), "path condition passes")
	c["level_paths"][1]["bogus"] = 1
	check(not v.validate("cards", c).is_empty(), "unknown path field refused")
	completed = true

func test_level_paths_flip_animation_plan():
	# The level-up step carries the old face, the new one and the path name; the extra Health lands with the flip.
	var g = make_game()
	var k = runner.put(g, 0, "base:kael")
	k["kills"] = 2
	g._settle()
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	g.apply({"type": "choose", "player": 0, "index": 1})
	var after = BattleFx.snapshot(g)
	var steps = BattleFx.plan(before, after, g.fx.slice(start), "full")
	var lv = steps.filter(func(s): return s["anim"] == "level_up")
	check(lv.size() == 1, "one flip")
	var s = lv[0]
	check(s["from"] == "base:kael" and s["card"] == "base:kael_warlord" and s["path_name"] == "Pit Warlord", "flip step: " + str(s))
	check(s["from_power"] == db.cards["base:kael"]["power"] and s["from_health"] == db.cards["base:kael"]["health"] and s["to_health"] == db.cards["base:kael_warlord"]["health"], "old and new numbers")
	check(steps.filter(func(st): return st["anim"] == "heal").is_empty(), "no heal number before the flip")
	check(BattleFx.duration(steps) >= 1.2, "the flip has time to play")
	# A chain of forms in one move flips once, from the first face to the last.
	var g2 = make_game()
	var r = runner.put(g2, 0, "base:rhoswen")
	var b2 = BattleFx.snapshot(g2)
	var s2 = g2.fx.size()
	g2.players[0]["counters"]["blocks"] = 7
	g2._settle()
	var chain = BattleFx.plan(b2, BattleFx.snapshot(g2), g2.fx.slice(s2), "reduced").filter(func(st): return st["anim"] == "level_up")
	check(chain.size() == 1 and chain[0]["from"] == "base:rhoswen" and chain[0]["card"] == "base:rhoswen_dawn" and not chain[0]["big"], "chain: one flip to the last form")
	# The widget shows its old face until the flip.
	var w = CardWidget.new()
	w.setup({"id": "base:kael_warlord", "name": "Kael, Pit Warlord", "power": 4, "health": 5, "kind": "champion", "type": "unit"}, "none", true)
	var make = func(id, sz):
		var c = CardWidget.new()
		c.setup({"id": id, "name": db.cards[id]["name"], "power": db.cards[id]["power"], "health": db.cards[id]["health"], "kind": "champion", "type": "unit"}, "none", true)
		return c
	BattleFx._old_face(w, s, make)
	check(w.info["name"] == "Kael, Pit Hunter" and w.info["power"] == db.cards["base:kael"]["power"] and w.info["health"] == db.cards["base:kael"]["health"] and w.has_meta("new_face"), "old face shown: " + str(w.info))
	check(w.get_meta("new_face")["name"] == "Kael, Pit Warlord", "new face kept for the flip")
	BattleFx._show_face(w, w.get_meta("new_face"))
	check(w.info["name"] == "Kael, Pit Warlord" and w.name_label.text == "Kael, Pit Warlord", "new face after the flip")
	w.free()
	completed = true
