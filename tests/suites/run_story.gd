extends "res://tests/suite.gd"
# The run told as a story (src/progression/run_story.gd) and the battle's own notes it is told from
# (src/engine/battle_tale.gd). The page that draws it: tests/suites/run_story_page.gd.
const RunStory = preload("res://src/progression/run_story.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")

func _battle(name, more = {}):
	var b = {"name": name, "type": "normal", "won": true, "rounds": 5, "dealt": 20, "taken": 0, "best_hit": 6, "cards": 8, "spells": 2, "kills": 3,
		"levelups": 0, "plays": {"base:spark": 1}, "left": 20, "max": 20, "low": -1, "foe_left": 0, "foe_max": 20, "foe": "base:recruit", "how": "nexus", "breaks": 0, "ults": 0,
		"form": "", "turn": {"round": 3, "dmg": 6, "kills": 1, "levels": 0, "ultimates": 0, "breaks": 0, "cards": ["base:spark"], "form": "", "score": 12.0}}
	b.merge(more, true)
	return b

func _state(battles, status = "won"):
	var st = {"champion_id": "base:champ_veyra", "adventure": "base:adv_ashen_road", "status": status, "deck": [], "powers": [], "stats": {}, "deck_id": "base:starter_veyra"}
	for b in battles:
		RunRecap.add_battle(st, b)
	return st

func _kinds(scenes):
	return scenes.map(func(m): return m["k"])

func _one(scenes, kind):
	var hit = scenes.filter(func(m): return m["k"] == kind)
	return hit[0] if hit.size() == 1 else {}

func test_story_has_best_turn_toughest_foe_and_ending():
	var st = _state([_battle("Moor Hounds"),
		_battle("Iron Warden", {"type": "boss", "rounds": 9, "taken": 18, "left": 4, "low": 2, "foe": "base:shieldbearer"}),
		_battle("Clockkeeper", {"turn": {"round": 6, "dmg": 31, "kills": 2, "levels": 0, "ultimates": 1, "breaks": 0, "cards": ["base:spark", "base:recruit", "base:bolt"], "form": "", "score": 60.0}})])
	var s = RunStory.moments(st, db)
	var kinds = _kinds(s)
	check(kinds[0] == "start" and kinds[-1] == "end_won", "it opens with setting out and closes with the end: " + str(kinds))
	var best = _one(s, "best_turn")
	check(best["title"] == "31 damage" and best["text"].begins_with("Round 6 against Clockkeeper") and best["at"] == 3, "the best turn of the whole run: " + str(best))
	check(best["text"].contains("and 1 more") and best["text"].ends_with("2 enemies fell and your Ultimate landed."), "what was played and what it did: " + best["text"])
	var tough = _one(s, "toughest")
	check(tough["title"] == "Iron Warden" and tough["text"] == "Left you on 2 health, and fell in Round 9." and tough["pic"] == "card:base:shieldbearer", "the toughest foe: " + str(tough))
	check(kinds.find("toughest") < kinds.find("best_turn"), "the scenes stand in the order they happened")
	check(s.size() <= RunStory.MAX_SCENES, "no more scenes than the page holds")
	for m in s:
		check(not (m["title"] + m["text"]).contains("{") and m["title"] != "" and m["text"] != "", "every word is filled in: " + str(m))
		check(m["pic"] == "" or RunStory.picture(db, m["pic"]) != "", "its picture exists: " + m["pic"])
	completed = true

func test_lost_run_tells_the_close_call_and_where_it_ended():
	var lost = _battle("Warlord", {"won": false, "left": 0, "low": 0, "foe_left": 3, "foe_max": 30, "rounds": 7})
	lost.erase("how")
	var s = RunStory.moments(_state([_battle("Moor Hounds", {"taken": 9, "low": 11, "left": 11}), lost], "lost"), db)
	check(_one(s, "close_call").get("title", "") == "Moor Hounds" and _one(s, "toughest").is_empty(), "the fight that nearly ended it")
	check(s[-1]["k"] == "end_lost" and s[-1]["text"] == "So close: it had 3 health left in Round 7.", "where it ended: " + str(s[-1]))
	# lost at once: no won battle, so no toughest foe, and still a story
	s = RunStory.moments(_state([lost], "lost"), db)
	check(_kinds(s) == ["start", "best_turn", "end_lost"], "a run of one lost battle: " + str(_kinds(s)))
	# given up, and before any battle
	check(_kinds(RunStory.moments(_state([]), db, "abandoned")) == ["start", "end_left"], "a run given up at once")
	# a foe that won once and fell on the second try is the toughest, whatever else happened
	s = RunStory.moments(_state([lost, _battle("Warlord"), _battle("Boss", {"type": "boss", "low": 1, "left": 1, "rounds": 12})]), db)
	check(_one(s, "toughest")["title"] == "Warlord" and _one(s, "toughest")["text"].begins_with("It beat you once"), "beaten on the second try")
	completed = true

func test_notes_become_scenes_by_weight():
	var st = _state([_battle("A")])
	RunStory.note(st, "support", {"name": "Orla"}, "card:base:champ_orla")
	RunStory.note(st, "secret_boss")
	check(st["story"][1]["at"] == 1, "a note remembers after which battle it happened")
	RunRecap.add_battle(st, _battle("B"))
	var s = RunStory.moments(st, db)
	check(_one(s, "secret_boss").get("title", "") == "A", "{foe} is the battle it happened in")
	check(_one(s, "secret_boss").get("pic", "").begins_with("region:"), "the same foe is not drawn twice: a big moment shows the land instead")
	check(_one(s, "support").get("title", "") == "Orla", "{name} comes from the note")
	# more moments than fit: the heaviest stay
	for k in ["trial", "golden", "grudge", "revive", "hunter"]:
		RunStory.note(st, k, {"foe": k, "how": "x"}, "card:base:" + {"trial": "bolt", "golden": "pyre", "grudge": "iron_edge", "revive": "recruit", "hunter": "spark"}[k])
	s = RunStory.moments(st, db)
	check(s.size() == RunStory.MAX_SCENES and not _one(s, "secret_boss").is_empty() and _one(s, "support").is_empty(), "the biggest moments make the page: " + str(_kinds(s)))
	var n = st["story"].size()
	RunStory.note(st, "no_such_kind")
	check(st["story"].size() == n, "an unknown kind is not kept")
	for i in range(100):
		RunStory.note(st, "support", {"name": "x"})
	check(st["story"].size() == RunStory.MAX_NOTES and st["story"].any(func(x): return x["k"] == "secret_boss"), "endless runs drop the smallest notes")
	check(JSON.parse_string(JSON.stringify(st)) != null, "the notes are JSON-safe")
	completed = true

func test_perfect_timing_and_ultimates_have_scenes():
	var g = make_game()
	g._count(0, "perfect_timings", 1)
	g._count(0, "perfect_timings", 2)
	g._count(0, "ultimates", 1)
	g.players[0]["ult"] = {"name": "Stormfall", "card": "base:champ_veyra"}
	var b = RunRecap.battle_summary(g, 0, "Moor Hounds", "normal")
	check(b["perfects"] == 3 and b["ults"] == 1, "a battle keeps its perfect taps and Ultimates")
	check(b.get("ult", "") == "Stormfall" and b.get("ult_card", "") == "base:champ_veyra", "and which Ultimate it was, giant or not: " + str(b))
	var s = RunStory._from_battles({}, [_battle("A", {"perfects": 2}), _battle("B", {"perfects": 5}), _battle("C", {"perfects": 3})], db)
	var t = _one(s, "timing")
	check(t.get("title", "") == "B" and t["text"].begins_with("5 times") and t["at"] == 2, "the fight with the most perfect taps: " + str(t))
	check(_one(RunStory._from_battles({}, [_battle("A", {"perfects": 2})], db), "timing").is_empty(), "a tap or two is no scene")
	completed = true

func test_living_ground_and_the_rival_have_scenes():
	var g = make_game()
	check(not RunRecap.battle_summary(g, 0, "A", "normal").has("ground"), "plain ground is not noted")
	g.field = {"id": "wildfire"}
	check(RunRecap.battle_summary(g, 0, "A", "normal")["ground"] == "wildfire", "a battle keeps its living ground")
	var list = [_battle("A", {"ground": "wildfire"}), _battle("B", {"ground": "broken_elements", "taken": 15, "low": 3, "left": 5}), _battle("C", {"ground": "thin_ice", "won": false})]
	var s = _one(RunStory._from_battles({}, list, db), "ground")
	check(s.get("title", "") == "Broken Elements" and s["text"] == "B fell where the lanes burned, froze and flooded." and s["at"] == 2, "the hardest one won: " + str(s))
	s = _one(RunStory._from_battles({}, [_battle("A", {"ground": "wildfire"})], db), "ground")
	check(s["text"] == "A fell where the lanes burned.", "one kind of ground: " + str(s))
	check(_one(RunStory._from_battles({}, [_battle("A", {"ground": "gone"})], db), "ground").is_empty(), "a battlefield that no longer exists tells nothing")
	var st = _state([_battle("Hounds"), _battle("Kaito, the Iron Fist", {"type": "elite"}), _battle("Boss", {"type": "boss", "low": 2, "taken": 18, "left": 2})])
	RunStory.note(st, "rival", {"foe": "Kaito, the Iron Fist", "how": "Took 4 things."})
	check(_one(RunStory.moments(st, db), "rival").get("title", "") == "Kaito, the Iron Fist", "a rival beaten")
	completed = true

func test_giants_and_recruits_have_scenes():
	var giant = _battle("Hrimnar", {"type": "miniboss", "pic": "giant:hrimnar", "parts": 2})
	var st = _state([giant, _battle("Boss", {"type": "boss", "low": 2, "taken": 18, "left": 2})])
	RunStory.note(st, "recruit", {"name": "Elite Recruit"}, "card:base:recruit")
	var s = RunStory.moments(st, db)
	check(_one(s, "giant").get("text", "").contains("2 parts") and RunStory.picture(db, _one(s, "giant")["pic"]) != "", "a giant as its own painting: " + str(_one(s, "giant")))
	check(_one(s, "recruit").get("title", "") == "Elite Recruit", "a captain that changed sides")
	# the giant was the toughest foe too: one scene, not two
	s = RunStory.moments(_state([giant]), db)
	check(_one(s, "toughest").get("pic", "") == "giant:hrimnar" and _one(s, "giant").is_empty(), "never drawn twice")
	completed = true

func test_every_kind_is_complete():
	for k in RunStory.KINDS:
		var row = RunStory.KINDS[k]
		check(row.has("tag") and row.has("title") and row.has("text") and row.has("icon") and row.has("tint"), "KINDS row is whole: " + k)
		check(RunStory.FIXED.has(k) or int(row.get("weight", 0)) > 0, "it has a weight: " + k)
	completed = true

func test_runs_from_before_the_story_still_tell_one():
	# battles as saved by the last release: no turn, no Nexus heights, no foe card
	var old = {"name": "Old Foe", "type": "elite", "won": true, "rounds": 6, "dealt": 25, "taken": 7, "best_hit": 9, "cards": 9, "spells": 1, "levelups": 1, "kills": 4, "plays": {"base:spark": 4}}
	var st = _state([old, old.duplicate(true)])
	var s = RunStory.moments(st, db)
	check(_one(s, "best_turn").get("title", "") == "9 damage", "the biggest hit stands in for the best turn")
	check(_one(s, "toughest").get("text", "") == "Dealt 7 damage to your Nexus and lasted 6 rounds.", "the toughest foe by damage taken: " + str(_one(s, "toughest")))
	check(RunStory.road(RunStory.battles(st)).all(func(r): return r["left"] == -1.0), "no Nexus heights to draw")
	check(RunStory.epithet(st, db) != "", "and the run still earns a name")
	completed = true

func test_final_deck_marks_cards_from_the_road():
	var st = _state([])
	st["deck"] = Array(db.deck_list("base:starter_veyra")) + ["base:iron_edge", "base:iron_edge"]
	var began = st["deck"].size() - 2
	var d = RunStory.final_deck(st, db)
	var sum = 0
	var last = 0
	for e in d:
		sum += e["n"]
		check(int(db.cards[e["id"]]["cost"]) >= last, "cheapest first")
		last = int(db.cards[e["id"]]["cost"])
		check(e["new"] == (e["id"] == "base:iron_edge"), "only the card won on the road is new: " + e["id"])
	check(sum == began + 2, "every card is there")
	completed = true

func test_epithets():
	var clean = [_battle("A"), _battle("B"), _battle("C")]
	check(RunStory.epithet(_state(clean), db) == "the Untouched", "no damage at all")
	var close = [_battle("A", {"taken": 5, "low": 15}), _battle("B", {"taken": 18, "low": 2}), _battle("C", {"rounds": 9})]
	check(RunStory.epithet(_state(close), db) == "the Hard to Kill", "won on 2 health")
	check(RunStory.epithet(_state([_battle("A", {"won": false, "taken": 20})], "lost"), db) == "the Fallen", "lost at once")
	check(RunStory.first_name("Veyra, the Red Vow") == "Veyra" and RunStory.first_name("Old Kettu") == "Old Kettu", "first names")
	completed = true

func test_battles_keep_their_tale():
	var run = runner.new_run(7)
	runner.to_first_battle(run)
	var g = runner.play_run_battle(run)
	var b = RunRecap.battle_summary(g, 0, "Fight", "normal")
	var dmg = 0
	for r in g.tale.rounds[0]:
		dmg += int(g.tale.rounds[0][r]["dmg"])
	check(dmg == b["dealt"], "every round's damage adds up to what was dealt (%d of %d)" % [dmg, b["dealt"]])
	check(b["turn"]["dmg"] <= b["dealt"] and b["turn"]["round"] >= 1 and b["turn"]["round"] <= b["rounds"], "the best round is one of them: " + str(b["turn"]))
	check((b["taken"] == 0) == (b["low"] == -1) and (b["low"] == -1 or b["low"] <= b["left"]), "the lowest your Nexus stood: %d of %d" % [b["low"], b["left"]])
	check(b["foe"] != "" and db.cards[b["foe"]]["type"] == "unit", "a card stands for the foe: " + b["foe"])
	check(JSON.parse_string(JSON.stringify(b)) != null, "the summary is JSON-safe")
	# a look-ahead copy writes nothing, so the AI never adds to the story
	var c = g.clone()
	check(c.tale == null, "copies carry no tale")
	# the same moves tell the same story again: a battle left and resumed loses nothing
	var again = Combat.new(db, run.state["combat"]["seed"])
	again.setup(run.encounter_config())
	for a in g.history:
		again.apply(a)
	check(again.tale.best_round(again, 0) == g.tale.best_round(g, 0) and again.tale.low == g.tale.low, "a replayed battle tells the same story")
	completed = true
