extends "res://tests/suite.gd"

const WorldMaps = preload("res://src/content/world_maps.gd")
# Reward slots per adventure (2026-12-10, economy "reward_slots"): the first `count` different champions to win an
# adventure each fill a slot and get the slot reward; the world map shows how many are claimed and who won.
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const ADV = "base:adv_ashen_road"

func _win(prog, champ, adv = ADV):
	return prog.apply_run({"champion_id": champ, "champion": champ, "adventure": adv, "status": "won", "xp": 10,
		"stats": {"wins": 3}, "relics_found": [], "completed": []})

func test_first_champions_fill_the_slots():
	var prog = Progression.new(db, SaveSystem.new().new_profile("slots"))
	var eco = prog.economy()
	check(int(eco.get("reward_slots", {}).get("count", 0)) == 10, "ten slots per adventure")
	var old = eco["reward_slots"].duplicate(true)
	eco["reward_slots"]["count"] = 2
	var champs = db.champions.keys()
	champs.sort()
	var r1 = _win(prog, champs[0])
	check(r1.get("reward_slot", {}).get("slot", 0) == 1 and int(r1["reward_slot"]["rewards"].get("gemstones", 0)) == 15, "first champion: slot 1 paid: " + str(r1.get("reward_slot")))
	check(not _win(prog, champs[0]).has("reward_slot"), "the same champion again fills no slot")
	check(_win(prog, champs[1]).get("reward_slot", {}).get("slot", 0) == 2, "a second champion fills slot 2")
	check(not _win(prog, champs[2]).has("reward_slot"), "no slot left for a third")
	check(prog.reward_slots(ADV) == {"used": 2, "count": 2}, "2 of 2 claimed: " + str(prog.reward_slots(ADV)))
	check(prog.adventure_winners(ADV).size() == 3 and prog.adventure_winners(ADV).has(champs[2]), "every winner is listed")
	check(prog.reward_slots("base:adv_frostmere")["used"] == 0, "other adventures keep their own slots")
	var lost = prog.apply_run({"champion_id": champs[3], "champion": champs[3], "adventure": "base:adv_frostmere", "status": "lost", "xp": 0, "stats": {"wins": 0}, "relics_found": [], "completed": []})
	check(not lost.has("reward_slot"), "a loss fills nothing")
	eco["reward_slots"] = old
	completed = true

func test_world_map_shows_slots_and_winners():
	var ui = runner.make_adventure_ui()
	var keep = ui.profile.duplicate(true)
	ui.profile["champions"] = {}
	ui.progression = Progression.new(ui.db, ui.profile)
	_win(ui.progression, "base:champ_veyra")
	var wm = ui.menus.world_map()
	wm.open("base:champ_veyra")
	var at = WorldMaps.place_of(ADV, db.adventures[ADV])
	if at["map"] != "":
		wm.map_id = at["map"]
	wm.open_place(at["place"])
	wm.choose_adventure(ADV)
	var text = []
	for l in ui.screen_root.find_children("*", "Label", true, false):
		text.append(l.text)
	var all = "\n".join(PackedStringArray(text))
	check(all.contains("REWARDS 1 OF 10 CLAIMED"), "the adventure page shows the slots")
	check(all.contains("Won with: " + db.champions["base:champ_veyra"]["name"]), "and who won it")
	var row = ui.screen_root.find_child("AdvRow_" + ADV.replace(":", "_"), true, false)
	check(row != null and row.text.contains("1/10"), "the adventure row shows 1/10: " + (row.text if row != null else "no row"))
	var pins = ui.screen_root.find_children("Pin_*", "", true, false)
	check(pins.any(func(p): return p.tooltip_text.contains("rewards claimed")), "pins tell the rewards claimed")
	for k in keep:
		ui.profile[k] = keep[k]
	completed = true
