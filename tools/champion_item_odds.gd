extends SceneTree
# Measures champion item stop offers ({"choose": "item", "target": "champion"}): how often each offer goes on the
# main champion's card and how often the main champion is in the offer at all, with one and two support champions.
# godot --headless --path . -s tools/champion_item_odds.gd -- [seeds=N] [level=N] [stars] [step=N] [adventure=<id>]
# level/stars set the champion's progression like tools/simulate_adventure.gd (starting items fill the champion card).
# step=N plays every N-th champion (all champions of the base game and the bundled packs by default).
const CardDB = preload("res://src/engine/card_db.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func _initialize():
	var seeds = 20
	var level = 1
	var step = 1
	var adv = "base:adv_ashen_road"
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("seeds="):
			seeds = int(a.substr(6))
		if a.begins_with("level="):
			level = int(a.substr(6))
		if a.begins_with("step="):
			step = max(1, int(a.substr(5)))
		if a.begins_with("adventure="):
			adv = a.substr(10)
	var db = CardDB.new()
	db.load_pack("res://content/base")
	for p in load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db):
		print("pack problem: ", p)
	var profile = SaveSystem.new().new_profile("sim")
	var prog = Progression.new(db, profile)
	var champs = db.champions.keys()
	champs.sort()
	# tally[supports] = {offers, main, runs, main_in, no_main_target, empty}
	var tally = {1: {}, 2: {}}
	for k in tally:
		tally[k] = {"offers": 0, "main": 0, "runs": 0, "main_in": 0, "no_main_target": 0, "empty": 0, "main_first": 0}
	for ci in range(0, champs.size(), step):
		var champ = champs[ci]
		if args.has("stars"):
			var cid = prog.active_constellation(champ)
			if cid != "":
				profile["constellations"][cid] = db.constellations[cid]["nodes"].map(func(n): return n["id"])
		prog.record(champ)["xp"] = prog.total_xp_for_level(champ, level)
		var bonuses = prog.start_bonuses(champ)
		for s in range(1, seeds + 1):
			var run = AdventureRun.new(db)
			run.start(adv, champ, s * 7919 + ci, bonuses, [])
			for n_sup in [1, 2]:
				var cands = run._support_candidates("")
				if cands.is_empty():
					break
				run._add_support(cands[run.rng.next_int(cands.size())], 2)
				var main_card = run.state["champion"]
				var t = tally[n_sup]
				t["runs"] += 1
				# Does any champion item fit the main champion's card at all?
				var any_main = false
				for id in run._pool("item", ""):
					if db.items.has(id) and run.item_offered(id) and run.why_no_item_offer(id) == "":
						for i in run.item_targets(id, "champion"):
							if db.base_of(run.state["deck"][i]) == main_card:
								any_main = true
								break
					if any_main:
						break
				if not any_main:
					t["no_main_target"] += 1
				var offers = run._roll_item_offers(3, "", "champion")
				if offers.is_empty():
					t["empty"] += 1
				var hit = false
				for k in range(offers.size()):
					t["offers"] += 1
					if db.base_of(offers[k]["card"]) == main_card:
						t["main"] += 1
						hit = true
						if k == 0:
							t["main_first"] += 1
				if hit:
					t["main_in"] += 1
	for k in tally:
		var t = tally[k]
		print("supports=%d runs=%d offers=%d  on main card %.1f%%  main in offer %.1f%%  main first %.1f%%  main can't take any item %.1f%%" % [
			k, t["runs"], t["offers"], 100.0 * t["main"] / max(1, t["offers"]), 100.0 * t["main_in"] / max(1, t["runs"]),
			100.0 * t["main_first"] / max(1, t["runs"]), 100.0 * t["no_main_target"] / max(1, t["runs"])])
	quit(0)
