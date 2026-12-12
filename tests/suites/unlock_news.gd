extends "res://tests/suite.gd"
# What a run unlocked and what the next wins open (engagement round 12, 2026-12-12): Progression.apply_run reports
# result "unlocked" {champions, adventures} and "next_unlock" {wins, champions, adventures}; the results page lists
# them (AdventureScreens.result_lines "UNLOCKED" / "NEXT").
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func _prog() -> Progression:
	return Progression.new(db, SaveSystem.new("user://test_profiles_unlock_news").new_profile("un"))

func _won(adv = "base:adv_ashen_road") -> Dictionary:
	return {"status": "won", "adventure": adv, "champion_id": "base:champ_veyra", "xp": 0, "stats": {"wins": 3}, "relics_found": []}

func test_a_win_names_what_it_unlocked_and_what_comes_next():
	var p = _prog()
	var before = p.next_unlock()
	check(int(before.get("wins", 0)) == 1, "a new profile's next unlock is one win away (%s)" % str(before.get("wins")))
	check(not before.get("champions", []).is_empty(), "and it opens champions")
	var r = p.apply_run(_won())
	var opened = r.get("unlocked", {})
	check(not opened.get("champions", []).is_empty(), "the first win reports the champions it opened")
	for id in opened.get("champions", []):
		check(p.is_unlocked(id), "%s is open now" % id)
	check(before["champions"].all(func(id): return opened["champions"].has(id)), "the champions it promised")
	var next = r.get("next_unlock", {})
	check(int(next.get("wins", 0)) >= 1 and int(next.get("wins", 0)) + int(p.profile["adventures"]["won"]) > 1, "the next step is further on")
	var lost = p.apply_run({"status": "lost", "adventure": "base:adv_ashen_road", "champion_id": "base:champ_veyra", "xp": 0, "stats": {"wins": 1}, "relics_found": []})
	check(not lost.has("unlocked"), "a loss opens nothing")
	completed = true

func test_sandbox_has_no_next_step():
	var p = _prog()
	p.profile["sandbox"] = true
	check(p.next_unlock().is_empty(), "everything is open in the sandbox")
	completed = true

# The unlock ladder (Thomas, 2026-12-12: "Spread over first ~15 wins"): new profiles open one region or set per win.
var _pack_db = null

func _bdb():
	if _pack_db == null:
		_pack_db = runner.bundled_db()
	return _pack_db

func _bprog() -> Progression:
	return Progression.new(_bdb(), SaveSystem.new("user://test_profiles_unlock_news").new_profile("ul"))

func _pack_champ(pack: String, region: String) -> String:
	for id in _bdb().champions:
		if id.begins_with(pack + ":") and str(_bdb().champions[id].get("region", "")) == region and _bdb().champions[id].get("unlock", {}).keys() == ["adventures_won"]:
			return id
	return ""

func test_new_profiles_climb_the_ladder():
	var p = _bprog()
	p.start_ladder()
	check(p.profile.get("unlock_ladder") == "on" and p.ladder_on(), "a fresh profile climbs the ladder")
	var early = _pack_champ("astra_elight", str(_bdb().champions.values().filter(func(c): return str(c.get("id", "")).begins_with("astra_elight:"))[0].get("region", "")))
	check(early != "" and p.unlock_wins(early) == 3, "Eternal Light opens at 3 wins (%s)" % early)
	p.profile["adventures"]["won"] = 2
	var open2 = p.unlocked_now()["champions"]
	check(not open2.any(func(id): return id.begins_with("voidwar:") or id.begins_with("beyond:")), "two wins no longer open every set")
	check(open2.size() < 60, "only a few dozen open at two wins (%d)" % open2.size())
	p.profile["adventures"]["won"] = 16
	var all_open = _bdb().champions.keys().filter(func(id): return not p.is_unlocked(id) and _bdb().champions[id].get("unlock", {}).get("champion_level", {}).is_empty())
	check(all_open.is_empty(), "everything is open by 16 wins (%s)" % str(all_open.slice(0, 5)))
	p.profile["adventures"]["won"] = 2
	var next = p.next_unlock()
	check(int(next.get("wins", 0)) == 1 and not next.get("champions", []).is_empty(), "the next step is one win away and names champions")
	completed = true

func test_ladder_steps_report_on_the_results_page():
	var p = _bprog()
	p.start_ladder()
	p.profile["adventures"]["won"] = 4
	var r = p.apply_run(_won())
	var opened = r.get("unlocked", {}).get("champions", [])
	check(not opened.is_empty() and opened.all(func(id): return id.begins_with("beyond:")), "the fifth win opens a Worlds Beyond step (%s)" % str(opened.slice(0, 3)))
	check(p.new_champions().size() == opened.size(), "they are marked new")
	p.seen_champion(opened[0])
	check(not p.new_champions().has(opened[0]), "looking clears the mark")
	completed = true

func test_older_profiles_keep_what_they_have():
	var p = _bprog()
	p.profile["adventures"]["won"] = 2
	p.start_ladder()
	check(p.profile["unlock_ladder"] == "old" and not p.ladder_on(), "two wins keep the old rules")
	check(p.is_unlocked(_pack_champ("voidwar", str(_bdb().champions.values().filter(func(c): return str(c.get("id", "")).begins_with("voidwar:"))[0].get("region", "")))), "so the Void War stays open")
	var q = _bprog()
	q.profile["adventures"]["won"] = 1
	var open_before = q.unlocked_now()["champions"]
	q.start_ladder()
	check(q.ladder_on(), "one win climbs the ladder")
	check(open_before.all(func(id): return q.is_unlocked(id)), "but keeps every champion it could already pick")
	var r = _bprog()
	r.profile["sandbox"] = true
	r.start_ladder()
	check(not r.profile.has("unlock_ladder"), "the sandbox keeps everything")
	completed = true

func test_results_page_lists_the_news():
	var ui = runner.make_adventure_ui()
	var a = ui.adventure_ui
	var champs = ui.db.champions.keys().slice(0, 6)
	var lines = a.result_lines({"unlocked": {"champions": champs}, "next_unlock": {"wins": 2, "champions": champs.slice(0, 1), "adventures": []}}, {}, true)
	var tags = lines.map(func(l): return l[0])
	check(tags.has("UNLOCKED") and tags.has("NEXT"), "both rows show (%s)" % str(tags))
	var got = lines.filter(func(l): return l[0] == "UNLOCKED")[0][1]
	check(got.begins_with("New: 6 champions of "), "a big step names its lands (%s)" % got)
	var nxt = lines.filter(func(l): return l[0] == "NEXT")[0][1]
	check(nxt.begins_with("Win 2 more adventures to unlock ") and nxt.contains(ui.db.champions[champs[0]]["name"]), "next names the champion (%s)" % nxt)
	completed = true
