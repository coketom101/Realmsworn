extends "res://tests/suite.gd"
# Reward card flips (src/ui/reward_reveal.gd, adventure_screens._reveal_rewards).
const RewardRevealT = preload("res://src/ui/reward_reveal.gd")
const Drama = preload("res://src/ui/drama/drama.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func test_reward_cards_flip_once_per_offer():
	var steps = RewardRevealT.plan(["common", "rare", "legendary"], "full")
	check(steps.size() == 3 and steps[0]["flip"] and steps[1]["at"] > steps[0]["at"], "each card turns over, one after another")
	check(not steps[0]["burst"] and steps[1]["burst"] and steps[2]["rarity"] == "legendary", "rare and better finish with a burst")
	check(RewardRevealT.plan(["epic"], "reduced")[0]["flip"] == false and not RewardRevealT.plan(["epic"], "reduced")[0]["burst"], "reduced effects: a fade")
	check(RewardRevealT.plan(["rare"], "off").is_empty(), "effects off: nothing")
	check(RewardRevealT.plan(["mystery"], "full")[0]["rarity"] == "common", "unknown rarity counts as common")
	check(RewardRevealT.duration(steps) > steps[2]["at"], "a reveal has a length")
	# on the reward screen
	SaveSystem.new("user://test_adv_profiles").delete_run("default")   # start fresh even after an earlier run
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["effects"] = "full"
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 314)
	var powers = ui.db.powers.keys().slice(0, 3)
	ui.run.state["status"] = "reward"
	ui.run.state["offer"] = {"kind": "power", "options": powers}
	ui.show_run()
	var plan = ui.adventure_ui.last_reveal_plan
	check(plan.size() == 3 and plan[0]["rarity"] == ui.db.powers[powers[0]].get("rarity", "common"), "the offer is revealed with each power's rarity")
	ui.show_run()
	check(ui.adventure_ui.last_reveal_plan.is_empty(), "shown again (a redraw): no second reveal")
	ui.run.state["offer"] = {"kind": "power", "options": [powers[2], powers[1], powers[0]]}
	ui.show_run()
	check(ui.adventure_ui.last_reveal_plan.size() == 3, "a new offer (a reroll) is revealed again")
	check(ui.adventure_ui.reward_rarity("champion", "x") == "legendary", "champions are legendary")
	check(ui.adventure_ui.reward_rarity("card", "base:veyra") == "epic" and ui.adventure_ui.reward_rarity("card", "base:recruit") == "common", "champion cards are epic, others as printed")
	completed = true

func _rarest(ui, rarity):
	for id in ui.db.cards:
		var c = ui.db.cards[id]
		if c.get("rarity", "") == rarity and c.get("reward_pool", false) and not c.get("champion", false):
			return id
	return ""

func test_you_feel_a_rare_one_coming():
	Drama.level = "full"
	var steps = RewardRevealT.plan(["legendary", "common", "epic", "common", "rare"], "full")
	check(steps.map(func(s): return s["index"]) == [0, 1, 2, 3, 4], "the plan keeps the offer's order")
	var turning = steps.duplicate()
	turning.sort_custom(func(a, b): return a["at"] < b["at"])
	check(turning.map(func(s): return s["rarity"]) == ["common", "common", "rare", "epic", "legendary"], "the plainest turns first, the rarest last")
	check(not steps[1].has("swell") and steps[4].has("swell") and steps[2].has("swell") and steps[0].has("swell"), "rare and better ones glow before they turn, plain ones don't")
	check(steps[0]["swell"][1] > steps[2]["swell"][1] and steps[2]["swell"][1] > steps[4]["swell"][1], "the rarer, the longer it swells")
	for s in steps:
		if s.has("swell"):
			check(s["at"] >= s["swell"][0] + s["swell"][1] - 0.001, "%s turns when its glow is at its height" % s["rarity"])
	# waiting: nothing for plain cards, one swell for three of a kind
	check(is_equal_approx(RewardRevealT.turned(RewardRevealT.plan(["common", "common", "common"], "full")), RewardRevealT.START + 2 * RewardRevealT.STEP + 2 * RewardRevealT.FLIP), "three plain cards wait for nothing")
	var three = RewardRevealT.plan(["legendary", "legendary", "legendary"], "full")
	check(is_equal_approx(three[2]["at"] - three[0]["at"], 2 * RewardRevealT.STEP), "three legendaries swell together")
	check(RewardRevealT.turned(steps) < 3.2, "the longest reveal stays short")
	Drama.level = "light"
	check(RewardRevealT.turned(RewardRevealT.plan(["common", "epic", "legendary"], "full")) < 2.0, "shorter on light")
	Drama.level = "off"
	var plain = RewardRevealT.plan(["legendary", "common"], "full")
	check(not plain[0].has("swell") and plain[0]["at"] < plain[1]["at"], "drama off: plain flips in the offer's order")
	Drama.level = "full"
	completed = true

func test_cards_glow_by_their_own_rarity():
	var ui = runner.make_adventure_ui()
	for r in ["common", "rare", "epic"]:
		check(ui.adventure_ui.reward_rarity("card", _rarest(ui, r)) == r, "a %s card counts as %s" % [r, r])
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	ui.profile["settings"]["effects"] = "full"
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 314)
	var cards = [_rarest(ui, "common"), _rarest(ui, "rare")]
	ui.run.state["status"] = "reward"
	ui.run.state["offer"] = {"kind": "card", "options": cards, "gilded": {cards[0]: "base:item_gilded"}}
	ui.show_run()
	check(ui.adventure_ui.last_reveal_plan.map(func(s): return s["rarity"]) == ["legendary", "rare"], "a gold-foil card glows gold")
	completed = true

func test_nothing_beside_a_face_down_card_gives_it_away():
	Drama.level = "full"
	var row = HBoxContainer.new()
	row.name = "RewardRow"
	var pair = HBoxContainer.new()
	var card = Button.new()
	var words = Label.new()
	row.add_child(pair)
	pair.add_child(card)
	pair.add_child(words)
	var alone = Button.new()
	row.add_child(alone)
	var steps = RewardRevealT.plan(["epic", "common"], "full")
	RewardRevealT.hold([card, alone], steps)
	check(RewardRevealT.companions(card) == [words] and RewardRevealT.companions(alone).is_empty(), "an item's words belong to its card")
	check(words.modulate.a == 0.0 and pair.modulate.a == 1.0, "they wait until it turns")
	check(card.get_node_or_null("RevealBack") != null, "face down")
	row.free()
	completed = true

func test_a_press_hurries_the_reveal():
	var show = RewardRevealT.Show.new()
	check(show.mouse_filter == Control.MOUSE_FILTER_STOP and not show.hurried, "no choice can be picked under its back")
	show.hurry()
	check(show.hurried, "a press runs the rest quickly")
	show.free()
	completed = true
