extends "res://tests/suite.gd"

# Engagement round 32: a healer also lets you train (one of TRAIN_OPTIONS card upgrades) instead of resting, only for
# boosted player power (RunPressure.healer_train); guided runs and Balanced keep the plain healer.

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
	check(run.can_train(), "a healer can train with boosted power")
	var nexus = int(run.state["nexus"])
	check(run.train(), "training starts")
	check(run.state["status"] == "reward" and str(run.state["offer"].get("kind", "")) == "upgrade", "it opens a card upgrade choice (%s)" % run.state["status"])
	check(run.state["offer"].get("options", []).size() <= AdventureRun.TRAIN_OPTIONS, "at most %d upgrades" % AdventureRun.TRAIN_OPTIONS)
	check(int(run.state["nexus"]) == nexus, "your Nexus is left as it is")
	check(not run.can_train(), "no second training once the choice is open")
	run.choose_reward(0)
	check(run.state["completed"].has(run.state["node"]), "taking the upgrade finishes the healer")
	completed = true

func test_balanced_and_guided_keep_the_plain_healer():
	check(not _at_healer("base:power_normal").can_train(), "no training under Balanced power")
	var run = _at_healer("base:power_story")
	run.state["guided"] = true
	check(not run.can_train(), "no training in the guided adventure")
	completed = true
