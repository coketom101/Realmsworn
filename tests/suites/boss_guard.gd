extends "res://tests/suite.gd"
# Break the boss (src/engine/boss_guard.gd, src/ui/guard_ui.gd) and Growing Ultimates (Heroics.upgrade_offer, grown;
# AdventureRun "ult_ups"): what wears a guard down, what a broken boss can't do, how it comes back, who has one, and
# how an Ultimate grows after a mid-boss.
const Heroics = preload("res://src/engine/heroics.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const GuardUI = preload("res://src/ui/guard_ui.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RunViewer = preload("res://src/ui/run_viewer.gd")

# A battle on round 1, your move, against a boss with a guard of 6.
func battle(mine = {}, guard = {"pips": 6, "hit_percent": 10, "hit_min": 4, "ultimate": 3, "more": 2}):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler, "chains": Heroics.chains()}, "enemy": {"cards": filler, "nexus": 60, "guard": guard}}
	cfg["player"].merge(mine)
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	for pl in gm.players:
		pl["gems"] = 10
		pl["mana"] = 10
	gm.priority = 0
	return gm

func test_what_wears_it_down():
	var gm = battle()
	var foe = gm.players[1]["guard"]
	check(foe["left"] == 6 and not gm.players[0].has("guard"), "only the boss has a guard")
	check(foe["hit"] == 6, "a big hit is a tenth of its Nexus: %d" % foe["hit"])
	gm.damage_nexus(1, 5)
	check(foe["left"] == 6, "a small hit does nothing")
	gm.damage_nexus(1, 6)
	check(foe["left"] == 5, "a big one takes a pip")
	gm.players[0]["hand"] = ["base:recruit", "base:recruit", "base:recruit"]
	for i in range(3):
		check(gm.apply({"type": "play", "player": 0, "index": 0}), "card %d" % (i + 1))
		gm.priority = 0
	check(foe["left"] == 3, "the third card of a chain takes two: %d left" % foe["left"])
	check(gm.fx.any(func(e): return e["t"] == "guard" and e["why"] == "chain" and e["off"] == 2), "and says so")
	completed = true

func test_a_broken_boss_loses_its_turn():
	var gm = battle()
	gm.players[0]["attack_token"] = false
	gm.players[1]["hand"] = ["base:recruit"]
	gm.summon(1, "base:recruit")
	gm.players[1]["attack_token"] = true
	gm.priority = 1
	check(gm.can_play(1, 0) and gm.can_attack(1), "before: it can act")
	BossGuard.wear(gm, 1, 99, "chain")
	check(BossGuard.broken(gm, 1), "broken")
	check(not gm.can_play(1, 0) and gm.why_not_playable(1, 0).contains("Broken"), "no cards")
	check(not gm.can_attack(1), "no attack")
	gm.players[1]["attack_token"] = true   # (a Rally does not help it either)
	check(not gm.can_attack(1), "not even with a new attack token")
	var acts = gm.legal_actions(1)
	check(acts.size() == 1 and acts[0]["type"] == "pass", "all it can do is pass: %s" % str(acts))
	check(gm.players[0]["attack_token"], "and you may attack again")
	check(gm.players[0]["counters"].get("guard_breaks", 0) == 1, "counted")
	var left = gm.players[1]["guard"]["left"]
	BossGuard.wear(gm, 1, 3, "hit")
	check(gm.players[1]["guard"]["left"] == left and gm.players[1]["guard"]["breaks"] == 1, "nothing more to break this round")
	# both pass: the next round its guard is back, longer, and it may act again
	gm.apply({"type": "pass", "player": 1})
	gm.apply({"type": "pass", "player": 0})
	check(gm.round_num == 2 and not BossGuard.broken(gm, 1), "over with the round")
	check(gm.players[1]["guard"]["left"] == 8 and gm.players[1]["guard"]["max"] == 8, "back with two more pips")
	check(gm.fx.any(func(e): return e["t"] == "guard_back"), "shown")
	completed = true

func test_a_broken_boss_still_blocks():
	var gm = battle()
	var mine = gm.summon(0, "base:recruit")
	var theirs = gm.summon(1, "base:recruit")
	gm.events.clear()
	BossGuard.wear(gm, 1, 99, "chain")
	check(gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": mine["uid"]}]}), "you attack")
	check(gm.apply({"type": "block", "player": 1, "blocks": {mine["uid"]: theirs["uid"]}}), "it may block")
	completed = true

func test_your_ultimate_hits_the_guard():
	var u = Heroics.ultimate_for({"playstyle": "midrange", "card": "base:veyra"})
	for held in [[], ["ult:guard_crusher"]]:
		var gm = battle({"ultimate": Heroics.grown(u, held)}, {"pips": 20, "ultimate": 3, "more": 2})
		gm.players[0]["ult"]["points"] = 100
		check(gm.apply({"type": "ultimate", "player": 0}), "it goes off")
		check(gm.players[1]["guard"]["left"] == (17 if held.is_empty() else 14), "%s: %d left" % [str(held), gm.players[1]["guard"]["left"]])
	completed = true

func test_battles_without_one_are_as_before():
	var gm = battle({}, {})
	check(not gm.players[1].has("guard"), "no guard in the config, none in the battle")
	BossGuard.wear(gm, 1, 5, "chain")
	check(not BossGuard.broken(gm, 1), "nothing to break")
	var copy = battle().clone()
	BossGuard.wear(copy, 1, 2, "hit")
	check(copy.players[1]["guard"]["left"] == 4, "a copy (the AI's look ahead) has its own guard")
	completed = true

func test_the_ai_with_a_broken_guard_passes():
	var gm = battle()
	gm.players[1]["hand"] = ["base:recruit", "base:recruit"]
	gm.summon(1, "base:recruit")
	BossGuard.wear(gm, 1, 99, "chain")
	gm.priority = 1
	var AI = load("res://src/ai/ai_player.gd")
	for level in ["easy", "normal", "hard"]:
		check(AI.new("midrange", level).choose(gm, 1)["type"] == "pass", level)
	completed = true

func test_upgrades_are_whole():
	var ups = Heroics.data()["upgrades"]
	var ids = {}
	for style in ups:
		check(style == "any" or Heroics.data()["cores"].has(style), style)
		check(ups[style].size() >= 3, "%s has a choice" % style)
		for u in ups[style]:
			check(not ids.has(u["id"]), "one id each: %s" % u["id"])
			ids[u["id"]] = true
			check(str(u["text"]).ends_with(".") and str(u["name"]) != "", "%s has its words" % u["id"])
			check(ArtFolder.find("powers", u["art"]) != "", "%s has a picture" % u["id"])
			check(u.has("effects") or u.has("need_percent") or u.has("start") or u.has("uses") or u.has("guard"), "%s does something" % u["id"])
			for e in u.get("effects", []):
				check(Vocab.OPS.has(e["op"]) and (not e.has("target") or Vocab.TARGETS.has(e["target"])), "%s: %s" % [u["id"], str(e)])
				check(not e.has("cards") or Vocab.HAND_CARDS.has(e["cards"]), "%s: %s" % [u["id"], str(e)])
	completed = true

func test_offers_and_growing():
	var champ = {"playstyle": "aggro", "card": "base:veyra"}
	var held = []
	for i in range(7):
		var offer = Heroics.upgrade_offer(champ, held, 1234)
		check(offer == Heroics.upgrade_offer(champ, held, 1234), "the same run gets the same offer")
		check(offer.size() == (2 if i < 3 else (1 if i < 3 + 4 else 0)) or i >= 3, "offer %d: %s" % [i, str(offer)])
		for id in offer:
			check(not held.has(id), "never one it has: %s" % id)
		if offer.is_empty():
			break
		held.append(offer[0])
	check(held.size() == 7, "three of its own, then the four any can have: %s" % str(held))
	check(Heroics.upgrade_offer(champ, held, 1234).is_empty(), "then no more")
	var u = Heroics.ultimate_for(champ)
	var g = Heroics.grown(u, held)
	check(g["need"] == 75 and g["start"] == 40 and g["uses"] == 2 and g["guard"] == 3, "the numbers: %s" % str([g["need"], g["start"], g["uses"], g["guard"]]))
	check(g["effects"].size() == u["effects"].size() + 3 and u["text"].length() < g["text"].length(), "the effects and the words")
	check(Heroics.grown(u, []) == u and Heroics.grown(u, ["ult:gone"])["effects"].size() == u["effects"].size(), "nothing held, or one that is gone, changes nothing")
	# in a battle: a head start, and twice
	var gm = battle({"ultimate": g})
	check(gm.players[0]["ult"]["points"] >= 30, "40%% of 75 and what the first round adds: %d" % gm.players[0]["ult"]["points"])
	for i in range(2):
		gm.players[0]["ult"]["points"] = 75
		gm.priority = 0
		check(gm.apply({"type": "ultimate", "player": 0}), "use %d" % (i + 1))
	gm.players[0]["ult"]["points"] = 75
	check(gm.players[0]["ult"]["used"] and not gm.can_ultimate(0), "and no third time")
	completed = true

# A run standing on its first mid-boss, the battle about to be won.
func at_midboss(heroics: bool) -> Variant:
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:starter_veyra", 5)
	for n in run.adventure()["nodes"]:
		if run.is_midboss(n):
			run.state["node"] = n["id"]
			run.state["status"] = "combat"
			run.state["combat"] = {"seed": 1, "history": [], "rules": Combat.RULES, "heroics": heroics}
			return run
	return null

func test_a_midboss_grows_it():
	for on in [false, true]:
		var run = at_midboss(on)
		check(run != null, "the road has a mid-boss")
		var cfg = run.encounter_config()
		check(cfg["enemy"].has("guard") == on, "a guard only with Ultimates on")
		if on:
			check(cfg["enemy"]["guard"]["pips"] == int(Heroics.data()["guard"]["midboss"]), "a mid-boss's guard")
		run.finish_combat(0, 10)
		var seen = 0
		var steps = 0
		while run.state["status"] == "reward" and steps < 12:
			steps += 1
			if run.state["offer"]["kind"] == "ultimate":
				seen += 1
				check(run.state["offer"]["options"].size() == 2 and run.why_cannot_reroll() != "", "two to choose from, no reroll")
				var pick = run.state["offer"]["options"][1]
				run.choose_reward(1)
				check(run.state["ult_ups"] == [pick], "kept with the run")
				check(run.my_ultimate().get("grown", []).size() == 1, "and it grew")
				check(RunViewer.sections(db, run.state)["powers"].any(func(e): return e["id"] == pick), "the run viewer lists it")
			else:
				run.choose_reward(-1)
		check(seen == (1 if on else 0), "Ultimates %s: %d offers" % ["on" if on else "off", seen])
	completed = true

func test_the_map_says_so():
	var Feel = load("res://src/ui/adventure_feel.gd")
	var mid = {"type": "boss", "next": ["b"], "reward": {"gold": 10}}
	var words = func(n, on): return Feel.stakes(null, n, on).map(func(s): return s[1])
	check("GUARD 6: BREAK IT" in words.call(mid, true) and "Your Ultimate grows" in words.call(mid, true), str(words.call(mid, true)))
	check("GUARD 8: BREAK IT" in words.call({"type": "boss", "next": []}, true) and not "Your Ultimate grows" in words.call({"type": "boss", "next": []}, true), "the last boss")
	check(not words.call(mid, false).any(func(w): return w.begins_with("GUARD")), "not with Ultimates off")
	completed = true

func test_the_picture():
	var gm = battle()
	check(GuardUI.words(gm, 1).contains("Guard 6 of 6") and GuardUI.words(gm, 0) == "", "words")
	var bar = GuardUI.Bar.new().setup(gm.players[1]["guard"], 160.0)
	check(bar.pip(0).position.x > 0 and bar.pip(5).end.x <= 160.0, "every pip is in the bar")
	bar.free()
	# the pip goes when the hit lands, the break after it
	var plan = GuardUI.steps([{"t": "guard", "p": 1, "off": 1, "left": 0, "max": 6, "why": "hit"}, {"t": "guard_break", "p": 1}], [{"anim": "nexus_hit", "at": 0.9, "side": 1}], true)
	var at = {}
	for s in plan:
		at[s["anim"]] = s["at"]
	check(at["guard"] >= 0.9 and at["guard_break"] > at["guard"], "in that order: %s" % str(at))
	var ui = runner.make_ui(3)
	ui.start_config({"name": "Boss", "player": {"deck": "base:starter_veyra"}, "enemy": {"deck": "base:starter_orla", "guard": {"pips": 6}}}, 3)
	check(ui.guard_widgets[1] != null and ui.guard_widgets[1].most == 6 and ui.guard_widgets[0] == null, "the boss's hero carries it")
	BossGuard.wear(ui.game, 1, 6, "chain")
	ui._refresh()
	check(ui.hero_widgets[1].get_node_or_null("GuardCracks") != null, "cracks while it is broken")
	completed = true
