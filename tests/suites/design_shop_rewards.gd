extends "res://tests/suite.gd"
# A better version of the design, part 2 (2026-12-25): the shop's price tags and its upgrades in line with the other
# wares, offered cards without a green ring, item plates and champion paintings on reward pages.
const CardWidget = preload("res://src/ui/card_widget.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")

func _shown(ui, pattern) -> Array:
	return ui.screen_root.find_children(pattern, "", true, false).filter(func(c): return not c.is_queued_for_deletion() and not c.name.begins_with("@"))

func test_shop_wares_wear_price_tags():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("shop")
	var wares = ui.run.state["offer"]["items"]
	var tags = _shown(ui, "Price")
	check(tags.size() == wares.size(), "a price tag under every ware (%d of %d)" % [tags.size(), wares.size()])
	var title = _shown(ui, "ShopHead")
	check(title.size() == 1 and title[0].get_child(0).text == str(ui.run.current_node()["name"]).to_upper(), "the market says its name")
	var choice = _shown(ui, "UpgradeChoice")
	check(choice.size() == 1 and choice[0].get_child(0).get_child_count() == 2, "an upgrade shows its two versions side by side")
	var sizes = {}
	for i in range(wares.size()):
		for c in _shown(ui, "Ware%d" % i)[0].find_children("*", "Button", true, false):
			if c is CardWidget:
				sizes[c.custom_minimum_size] = true
				check(c.mark in ["offer", "none"], "no green ring on what is for sale")
	check(sizes.size() == 1, "every card on the shelf is the same size (%s)" % [sizes.keys()])
	# a tap on the tag of a single card buys it; the upgrade's tag does nothing by itself
	var at = -1
	for i in range(wares.size()):
		if ui.run.why_cannot_buy(i) == "" and wares[i]["kind"] == "card":
			at = i
			break
	check(at >= 0, "a card you can pay for")
	var gold = int(ui.run.state["gold"])
	for down in [true, false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		_shown(ui, "Ware%d" % at)[0].find_child("Price", true, false).gui_input.emit(e)
	check(ui.run.state["offer"]["items"][at]["sold"] and int(ui.run.state["gold"]) < gold, "a tap on the price buys the card")
	ui.abandon_run()
	ui.free()
	completed = true

func test_chosen_reward_glows_gold():
	var a = CardWidget.new()
	var b = CardWidget.new()
	a.mark = "offer"
	b.mark = "offer"
	RewardFeel.mark_pick([a, b], 1)
	check(a.mark == "offer" and b.mark == "selected", "only the chosen card glows")
	RewardFeel.mark_pick([a, b], 0)
	check(a.mark == "selected" and b.mark == "offer", "and the glow follows a second thought")
	a.free()
	b.free()
	completed = true

func test_item_rewards_stand_over_their_plates():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("item_reward")
	var n = ui.run.state["offer"]["options"].size()
	var pairs = _shown(ui, "ItemOfferPair*")
	check(pairs.size() >= 1 and pairs[0] is VBoxContainer, "PC: the plate stands under its card")
	var plates = ui.screen_root.find_children("ItemPlateTap", "", true, false).filter(func(c): return not c.is_queued_for_deletion())
	check(plates.size() == n, "one plate a choice")
	ui.abandon_run()
	ui.free()
	completed = true

func test_support_champions_show_their_paintings():
	var ui = runner.make_adventure_ui()
	ui.screenshot_setup("support_reward")
	var n = ui.run.state["offer"]["options"].size()
	var pics = ui.screen_root.find_children("SupportBanner", "", true, false).filter(func(c): return not c.is_queued_for_deletion())
	check(pics.size() == n, "a painting over every column (%d of %d)" % [pics.size(), n])
	for p in pics:
		check(p.face and p.custom_minimum_size.y >= 110.0 and p.title != "", "cut to the face, with the champion's name")
	ui.abandon_run()
	ui.free()
	completed = true
