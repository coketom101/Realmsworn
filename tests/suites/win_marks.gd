extends "res://tests/suite.gd"
# Win marks (src/progression/win_marks.gd): a seal per champion and adventure, the hardest win on the portrait.
const WinMarks = preload("res://src/progression/win_marks.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const CHAMP = "base:champ_veyra"

func _named(n, name) -> Variant:
	if n.is_queued_for_deletion():
		return null
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func _won(adv, extra = {}):
	var st = {"status": "won", "adventure": adv, "champion_id": CHAMP, "xp": 0, "stats": {"wins": 3}}
	st.merge(extra, true)
	return st

func test_wins_leave_seals_and_the_hardest_is_kept():
	var profile = SaveSystem.new().new_profile("tmarks")
	var pr = Progression.new(db, profile)
	check(WinMarks.seal(profile, CHAMP, "base:adv_ashen_road").is_empty(), "no seal before a win")
	check(WinMarks.champion_best(db, profile, CHAMP).is_empty(), "no portrait seal before a win")
	pr.apply_run({"status": "lost", "adventure": "base:adv_frostmere", "champion_id": CHAMP, "xp": 0, "stats": {}})
	check(WinMarks.seal(profile, CHAMP, "base:adv_frostmere").is_empty(), "a loss leaves no seal")
	pr.apply_run(_won("base:adv_ashen_road"))
	var s = WinMarks.seal(profile, CHAMP, "base:adv_ashen_road")
	check(s.get("tier", 0) == 1 and s["name"] == "Won" and s["wins"] == 1, "a plain win is a tier 1 seal: " + str(s))
	pr.apply_run(_won("base:adv_ashen_road", {"prestige": 2, "heat": 3}))
	pr.apply_run(_won("base:adv_ashen_road"))
	s = WinMarks.seal(profile, CHAMP, "base:adv_ashen_road")
	check(s["tier"] == 3 and s["name"] == "Won at Silver" and s["heat"] == 3 and s["wins"] == 3, "the best seal stays after an easier win: " + str(s))
	pr.apply_run(_won("base:adv_crown_of_ash"))
	var best = WinMarks.champion_best(db, profile, CHAMP)
	check(best["adventure"] == "base:adv_crown_of_ash" and best["difficulty"] == 5 and best["count"] == 2, "the hardest adventure shows: " + str(best))
	pr.apply_run(_won("base:adv_nightmare_hollowfen"))
	best = WinMarks.champion_best(db, profile, CHAMP)
	check(best["nightmare"] and best["adventure"] == "base:adv_nightmare_hollowfen", "a Nightmare beats every normal adventure")
	check(WinMarks.best_text(best).contains("Nightmare 7"), "words: " + WinMarks.best_text(best))
	check(WinMarks.champions_won(profile, "base:adv_ashen_road") == 1, "one champion has won it")
	# an old save: wins with no mark read as a plain win
	profile["champions"]["base:champ_orla"] = {"xp": 0, "adventures": {"base:adv_ashen_road": {"won": 2, "lost": 1}}}
	check(WinMarks.seal(profile, "base:champ_orla", "base:adv_ashen_road")["tier"] == 1, "old wins are tier 1")
	check(WinMarks.champions_won(profile, "base:adv_ashen_road") == 2, "two champions now")
	completed = true

func test_portraits_and_adventure_tiles_show_them():
	var ui = make_ui(61)
	ui.saves.save("marks_test", ui.saves.new_profile("marks_test"))
	ui.use_profile("marks_test")
	ui.saves.delete_run(ui.PROFILE)
	ui.progression.apply_run(_won("base:adv_ashen_road", {"prestige": 1}))
	ui.menus.adventure_setup().open_home()
	ui.menus.setup.set_tab("champion")
	var pick = _named(ui.screen_root, "SetupPick_" + CHAMP.replace(":", "_"))
	check(pick != null and pick.win_best.get("adventure", "") == "base:adv_ashen_road", "the champion's portrait carries its seal")
	if pick != null:
		check(pick._get_tooltip(Vector2.ZERO).contains("Hardest win"), "and says so in its tooltip")
	ui.menus.adventure_setup().open_champion(CHAMP)
	ui.menus.setup.open_picker()
	var p = ui.menus.setup.picker
	p.jump("adventures")
	var tile = _named(ui.screen_root, "ChooseAdv_base_adv_ashen_road")
	check(tile != null and tile.seal.get("tier", 0) == 2, "the adventure tile shows the Bronze seal")
	if tile != null:
		check(str(tile.lines).contains("won with 1 champion"), "and how many champions won it: " + str(tile.lines))
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
