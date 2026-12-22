extends "res://tests/suite.gd"

# Engagement round 36: the TRAVEL card says what a stop does, and NEW marks a kind of stop a new player has never
# entered (src/progression/stop_guide.gd).

const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const StopGuide = preload("res://src/progression/stop_guide.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func test_every_travel_stop_kind_has_a_sentence():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 4)
	for kind in StopGuide.KINDS:
		var text = StopGuide.purpose(run, {"type": kind})
		check(text != "" and text.length() <= 120, "%s has a short sentence (%s)" % [kind, text])
	check(StopGuide.purpose(run, {"type": "encounter"}) == "", "battle stops use their own preview")
	check(StopGuide.purpose(run, {"type": "removal", "removals": 2}).begins_with("Remove up to 2 cards"), "removal names its count")
	var camp = StopGuide.purpose(run, {"type": "healer", "heal": 12})
	check(camp.contains("12"), "a camp names how much it heals: " + camp)
	check(StopGuide.purpose(run, {"type": "gold", "reward": {"gold": 35}}).begins_with("35 gold"), "a gold stop names its gold")
	check(StopGuide.purpose(run, {"type": "item", "reward": {"choose": "item", "target": "champion"}}).contains("champions"), "a champion item stop says so")
	completed = true

func test_new_marks_only_for_a_new_player():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	check(not StopGuide.is_new(prog, "shop"), "older profiles see no NEW")
	prog.profile["unlock_ladder"] = "on"
	check(StopGuide.is_new(prog, "shop") and StopGuide.is_new(prog, "trader"), "a new player has seen no stops")
	check(not StopGuide.is_new(prog, "encounter"), "battle stops are not marked")
	check(StopGuide.saw(prog, "shop"), "entering a shop records it")
	check(not StopGuide.saw(prog, "shop"), "only once")
	check(not StopGuide.is_new(prog, "shop") and StopGuide.is_new(prog, "trader"), "the shop is no longer new, the trader still is")
	completed = true

func test_the_travel_card_shows_it():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	ui.profile["unlock_ladder"] = "on"
	ui.profile.erase("seen_stops")
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 314)
	var adv = ui.db.adventures["base:adv_ashen_road"].duplicate(true)
	var shop = adv["nodes"].filter(func(n): return n["type"] == "shop")[0].duplicate(true)
	shop["x"] = 0
	shop["y"] = 0
	shop["next"] = []
	adv["nodes"] = [shop]
	adv["start"] = {"nodes": [shop["id"]]}
	ui.run.state["generated"] = adv
	ui.show_run()
	ui.adventure_ui.open_stop_popup(shop["id"])
	var card = ui.adventure_ui.stop_preview
	var what = card.find_child("StopPopupWhat", true, false) if card != null else null
	check(what != null and what.text.begins_with("Spend gold"), "the TRAVEL card says what a shop does")
	check(card != null and card.find_child("StopPopupNew", true, false) != null, "and that it is new to this player")
	var go = card.find_child("StopTravel", true, false) if card != null else null
	if go != null:
		go.pressed.emit()
	check(ui.run.state["status"] == "shop", "TRAVEL enters the shop (%s)" % ui.run.state["status"])
	check(ui.profile.get("seen_stops", []).has("shop"), "and records it")
	ui.show_run()
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
