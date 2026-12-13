extends "res://tests/suite.gd"
# Engagement round 24 (enemy rules 12): support champions crowded your own champion out of "draw a champion" effects
# (Champion's Call took the first champion card in the deck, and a support champion in hand stopped it), so taking a
# support made runs harder: the 3-star road was won 98.6% skipping supports vs ~90% taking them. Adventure battles
# now name your champion as the side's "lead" and those draws pick it first.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const CALL = "base:power_champions_call"

func _battle(deck, lead, hand_first = []):
	var g = Combat.new(db, 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cards = hand_first.duplicate()
	for i in range(12 - hand_first.size()):
		cards.append("base:recruit")
	cards.append_array(deck)
	var side = {"cards": cards, "powers": [CALL], "no_shuffle": true}
	if not lead.is_empty():
		side["lead"] = lead
	g.setup({"player": side, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _in_hand(g, card) -> int:
	return g.players[0]["hand"].filter(func(id): return db.champion_kind(id) == db.champion_kind(card)).size()

func test_champions_call_draws_your_champion_before_a_support():
	var buried = ["base:tamsin", "base:tamsin", "base:veyra", "base:veyra"]
	var g = _battle(buried, [])
	check(_in_hand(g, "base:tamsin") == 1 and _in_hand(g, "base:veyra") == 0, "without a lead the first champion in the deck comes (a support)")
	g = _battle(buried, ["base:veyra"])
	check(_in_hand(g, "base:veyra") == 1 and _in_hand(g, "base:tamsin") == 0, "with Veyra as the lead, Veyra comes")
	# a support champion already in the opening hand no longer stops the draw; the lead in hand still does
	g = _battle(["base:veyra"], ["base:veyra"], ["base:tamsin"])
	check(_in_hand(g, "base:tamsin") == 1 and _in_hand(g, "base:veyra") == 1, "a support in hand: your champion is still drawn")
	g = _battle(["base:veyra"], ["base:veyra"], ["base:veyra"])
	check(_in_hand(g, "base:veyra") == 1, "your champion in hand: no second copy")
	# no lead champion left in the deck: any champion, as before
	g = _battle(["base:tamsin"], ["base:veyra"])
	check(_in_hand(g, "base:tamsin") == 1, "no lead in the deck: a support comes instead")
	completed = true

func test_adventure_battles_name_the_lead():
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", "base:champ_veyra", 7)
	run.state["power_fantasy"] = "base:power_story"   # boosted player power (rules 16: Balanced has no lead)
	check(run.lead_cards() == [str(db.champions["base:champ_veyra"]["card"])], "the run's champion leads: %s" % [run.lead_cards()])
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			run.state["status"] = "combat"
			run.state["combat"] = {"seed": 5, "history": [], "enemy_tuning": 11}
			check(run.lead_cards().is_empty(), "a battle saved under enemy rules 11 has no lead (replays as before)")
			break
	completed = true

# Enemy rules 16: Balanced (not boosted) keeps its own tuning, so it has no lead; Power Fantasy and up do.
func test_balanced_has_no_lead():
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", "base:champ_veyra", 7)
	run.state["power_fantasy"] = "base:power_story"
	check(not run.lead_cards().is_empty(), "boosted power: your champion leads")
	run.state["power_fantasy"] = "base:power_normal"
	check(run.lead_cards().is_empty(), "plain power: no lead")
	completed = true
