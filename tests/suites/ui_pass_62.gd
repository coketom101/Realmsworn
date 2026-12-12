extends "res://tests/suite.gd"
# UI pass 62 (2026-12-12): story and trader choices show what they pay and cost as icons at their right end.
const OptionIcons = preload("res://src/ui/option_icons.gd")

func test_outcome_kinds():
	check(OptionIcons.kinds_for("Lose 3 Nexus health, choose a power") == ["heart", "power"], "health is a heart, then the power")
	check(OptionIcons.kinds_for("Pay 20 gold, heal 6") == ["coin", "heal"], "gold, then healing (not a heart)")
	check(OptionIcons.kinds_for("Buy a reroll, 25 gold") == ["reroll", "coin"], "a trader's service, then its price")
	check(OptionIcons.kinds_for("Gain 15 gold and 15 gold") == ["coin"], "each kind once")
	check(OptionIcons.kinds_for("Walk away") == [], "nothing named, no icons")
	check(OptionIcons.kinds_for("A relic, an item, a card, a battle").size() == OptionIcons.MOST, "at most three")
	completed = true

func test_event_options_carry_icons():
	var ui = make_ui(62)
	ui.screenshot_setup("event")
	var opts = ui.screen_root.find_children("EventOption*", "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	check(not opts.is_empty(), "the event shows its choices")
	var with_icons = opts.filter(func(b): return b.get_node_or_null("OptionIcons") != null)
	check(not with_icons.is_empty(), "choices that name an outcome show its icons")
	for b in with_icons:
		var m = b.get_node_or_null("OptionText")
		check(m != null and m.get_theme_constant("margin_right") > 18, "the words keep clear of the icons")
	ui.free()
	completed = true
