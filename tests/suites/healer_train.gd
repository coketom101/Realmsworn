extends "res://tests/suite.gd"

# The camp at a healer (2026-12-22): rest, train (one of TRAIN_OPTIONS card upgrades, engagement round 32) or scout the
# next boss. Every power setting has it; the guided adventure keeps the plain healer.

const MapFog = preload("res://src/adventure/map_fog.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func _at_healer(power):
	var run = AdventureRun.new(db)
	run.start("base:adv_undercity", "base:champ_veyra", 9)
	run.state["power_fantasy"] = power
	for n in run.adventure()["nodes"]:
		if n["type"] == "healer":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "healer"
	return run

func test_training_offers_card_upgrades():
	var run = _at_healer("base:power_story")
	check(run.can_train(), "a healer can train")
	var nexus = int(run.state["nexus"])
	check(run.train(), "training starts")
	check(run.state["status"] == "reward" and str(run.state["offer"].get("kind", "")) == "upgrade", "it opens a card upgrade choice (%s)" % run.state["status"])
	check(run.state["offer"].get("options", []).size() <= AdventureRun.TRAIN_OPTIONS, "at most %d upgrades" % AdventureRun.TRAIN_OPTIONS)
	check(int(run.state["nexus"]) == nexus, "your Nexus is left as it is")
	check(not run.can_train(), "no second training once the choice is open")
	run.choose_reward(0)
	check(run.state["completed"].has(run.state["node"]), "taking the upgrade finishes the healer")
	completed = true

func test_only_the_guided_adventure_keeps_the_plain_healer():
	check(_at_healer("base:power_normal").can_train(), "Balanced runs can train too")
	var run = _at_healer("base:power_story")
	run.state["guided"] = true
	check(not run.can_train() and not run.can_scout(), "no training or scouting in the guided adventure")
	completed = true

func test_scouting_weakens_the_next_boss():
	var run = _at_healer("base:power_story")
	var here = run.state["node"]
	var boss = run.scout_target()
	check(boss != null and boss["type"] == "boss" and run.can_scout(), "the camp can scout the next boss")
	run.state["node"] = boss["id"]
	var before = int(run.encounter_config()["enemy"]["nexus"])
	run.state["node"] = here
	check(run.scout() and run.state["completed"].has(here), "scouting takes the camp's one turn")
	run.state["node"] = boss["id"]
	var after = int(run.encounter_config()["enemy"]["nexus"])
	check(after == int(round(before * 0.8)), "the boss starts with a fifth less health (%d, was %d)" % [after, before])
	var fog = MapFog.fogged(run.adventure(), run.state)
	check(not fog.has(str(boss["id"])), "and the road to it is in sight")
	run.state["node"] = here
	run.state["status"] = "healer"
	check(not run.can_scout() or run.scout_target()["id"] != run.state["scouted"], "the same boss is not scouted twice")
	completed = true
