extends "res://tests/suite.gd"
# Gap list #6 and #7 (2026-12-06): a battle stop's preview draws the enemy's powers as icons with their words and
# its deck style as chips; holding a stop (or right-clicking it) shows the preview; the champion page has a Record tab.
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const ChampionStats = preload("res://src/progression/champion_stats.gd")
const NodeButton = preload("res://src/ui/node_button.gd")

func _newest(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false)
	return null if all.is_empty() else all[-1]

func _map_ui():
	var ui = make_ui(71)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	ui.show_run()
	return ui

# A battle stop whose enemy has at least one power, else any battle stop.
func _battle_with_powers(ui) -> String:
	var any = ""
	for n in ui.run.adventure()["nodes"]:
		if AdventureFeel.previews(n) and not ui.run.is_hidden(n):
			if any == "":
				any = n["id"]
			if not ui.run.stop_enemy_powers(n).is_empty():
				return n["id"]
	return any

func test_deck_summary_is_pure():
	var fake = {"cards": {"a": {"type": "unit", "cost": 2, "keywords": ["tough", "elusive"]}, "b": {"type": "spell", "cost": 4, "keywords": []},
		"c": {"type": "landmark", "cost": 3, "keywords": ["tough"]}}, "keywords": {"tough": {"name": "Tough"}, "elusive": {"name": "Elusive"}}}
	var d = AdventureFeel.deck_summary(_Db.new(fake), ["a", "a", "b", "c", "zzz"])
	check(d["total"] == 4 and d["units"] == 2 and d["spells"] == 1 and d["other"] == 1, "counts units, spells and the rest: %s" % d)
	check(is_equal_approx(d["avg_cost"], 2.8), "average cost %s" % d["avg_cost"])
	check(d["keywords"] == ["Tough", "Elusive"], "keywords most cards carry first: %s" % [d["keywords"]])
	check(AdventureFeel.enemy_cards(_Db.new({"decks": {"x": {"cards": {"a": 2, "b": 1}}}}), {"deck": "x"}).size() == 3, "named decks count repeats")
	completed = true

class _Db:
	var cards = {}
	var keywords = {}
	var decks = {}
	func _init(d):
		cards = d.get("cards", {})
		keywords = d.get("keywords", {})
		decks = d.get("decks", {})

func test_preview_draws_enemy_powers_and_style():
	var ui = _map_ui()
	var a = ui.adventure_ui
	var id = _battle_with_powers(ui)
	check(id != "", "the road has a battle stop")
	var n = ui.run.node(id)
	var brief = AdventureFeel.enemy_brief(ui.run, ui.db, n)
	var want = ui.run.stop_enemy_powers(n)
	check(brief["powers"].size() == want.size(), "every enemy power is in the brief (%d)" % want.size())
	check(brief["deck"]["total"] > 0, "the enemy deck is summed up")
	a.open_stop_preview(id)
	var pv = a.stop_preview
	check(pv != null, "the preview opens")
	var rows = pv.find_children("*", "", true, false).filter(func(c): return c.has_meta("power_id"))   # siblings can't share a name
	check(rows.size() == want.size(), "one row per enemy power (%d of %d)" % [rows.size(), want.size()])
	for r in rows:
		check(r.find_child("PowerIcon", true, false) != null, "each row has its round icon")
		check(str(r.find_child("PowerText", true, false).text) != "", "and its full words")
	if not want.is_empty():
		check(brief["powers"].any(func(p): return p["art_file"] != ""), "painted enemy power icons are found")
	var deck_words = pv.find_child("StopStyleLine", true, false)   # one quiet line since the clean-up pass (2026-12-23)
	check(deck_words != null and "%d units, %d spells" % [brief["deck"]["units"], brief["deck"]["spells"]] in deck_words.text, "the deck's units and spells show in one line")
	var details = str(pv.find_child("StopDetails", true, false).text)
	check(not details.contains("Enemy power:") and not details.contains("Enemy effect:"), "the words list no longer repeats the powers")
	check(details.contains("Nexus"), "but still says the Nexus")
	check(a.node_details(n).contains("Enemy:"), "the hover text keeps everything")
	a.close_stop_preview()
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_hold_or_right_click_opens_the_preview_of_an_open_battle():
	var ui = _map_ui()
	var a = ui.adventure_ui
	var buttons = ui.screen_root.find_children("*", "", true, false).filter(func(c): return c is NodeButton and c.has_meta("preview_stop") and c.visible)
	check(not buttons.is_empty(), "battle stops carry their preview")
	var shop = ui.screen_root.find_children("*", "", true, false).filter(func(c): return c is NodeButton and not c.has_meta("preview_stop"))
	check(not shop.is_empty(), "other stops do not")
	if not buttons.is_empty():
		var b = buttons[-1]
		# outside the scene tree nothing is laid out: give the clipping lists (page scroll, map pan) a size
		var q = b.get_parent()
		while q != null:
			if q is Control and q.clip_contents:
				q.size = Vector2(4000, 4000)
			q = q.get_parent()
		check(a._stop_at(ui.screen_root, b.get_global_rect().get_center()) == b, "the point finds its stop")
		check(ui.zoom_at(b.get_global_rect().get_center()), "a hold or right-click there opens it")
		check(a.stop_preview != null and ui.run.state["status"] == "map", "as a preview, without going in")
		a.close_stop_preview()
	check(not a.preview_at(Vector2(-500, -500)), "nowhere near a stop, nothing opens")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_champion_stats_summary():
	var advs = {"adventures": {"easy": {"name": "Easy Road", "difficulty": 1}, "hard": {"name": "Hard Road", "difficulty": 5},
		"night": {"name": "Night Road", "difficulty": 3, "nightmare": true}}}
	var db = _AdvDb.new(advs["adventures"])
	var rec = {"easy": {"won": 3, "lost": 1}, "hard": {"won": 0, "lost": 2}, "night": {"won": 2, "lost": 0}, "gone": {"won": 1, "lost": 0}}
	var runs = [{"status": "won", "adventure": "easy", "stats": {"wins": 6}, "totals": {"dealt": 40, "best_hit": 9},
			"battles": [{"rounds": 5}, {"rounds": 7}]},
		{"status": "lost", "adventure": "hard", "stats": {"wins": 2}, "totals": {"dealt": 15, "best_hit": 11}, "battles": [{"rounds": 9}]}]
	var s = ChampionStats.summary(db, rec, runs)
	check(s["won"] == 6 and s["lost"] == 3 and s["played"] == 9, "wins and losses over every adventure: %s/%s" % [s["won"], s["lost"]])
	check(s["win_rate"] == 67, "win rate %d" % s["win_rate"])
	check(s["nightmare_clears"] == 2 and s["cleared"] == 3, "Nightmare clears and adventures cleared")
	check(s["best"].get("id", "") == "night", "a Nightmare won is the best adventure: %s" % s["best"])
	check(s["rows"][0]["id"] == "night" and s["rows"][1]["id"] == "hard", "hardest first")
	check(s["rows"].any(func(r): return r["name"] == "Other adventures"), "an adventure no longer loaded still counts")
	check(s["recent"]["battles_won"] == 8 and s["recent"]["dealt"] == 55 and s["recent"]["best_hit"] == 11, "recent battle numbers")
	check(s["recent"]["fastest_win"] == 12 and s["recent"]["last"] == ["won", "lost"], "fastest win and last results")
	check(ChampionStats.short_text(s) == "6 wins, 3 losses", ChampionStats.short_text(s))
	var empty = ChampionStats.summary(db, {}, [])
	check(empty["played"] == 0 and empty["best"].is_empty() and ChampionStats.short_text(empty) == "", "a new champion has no record")
	completed = true

class _AdvDb:
	var adventures = {}
	func _init(a):
		adventures = a

func test_record_tab_on_the_champion_page():
	var ui = make_ui(72)
	var id = ui.db.champions.keys()[0]
	ui.progression.record(id)["adventures"] = {}   # a profile left by another test may hold runs (not saved here)
	ui.run_history.runs = []
	ui.menus.champion_tab = "record"
	ui.menus.show_champions(id)
	check(_newest(ui, "RecordEmpty") != null, "a champion without adventures says so")
	check(_newest(ui, "RecordChip") == null, "and has no record chip")
	var adv = ""
	for a in ui.db.adventures:
		if ui.db.adventures[a].get("nightmare", false):
			adv = a
			break
	check(adv != "", "the base game has a Nightmare")
	ui.progression.record(id)["adventures"][adv] = {"won": 2, "lost": 1}
	ui.menus.show_champions(id)
	var tiles = _newest(ui, "RecordTiles")
	check(tiles != null and tiles.get_child_count() == 5, "five big numbers")
	check(_newest(ui, "RecordBest") is HFlowContainer, "the best adventure is named")
	check(_newest(ui, "RecordChip") != null, "the hero shows the short record")
	check(ui.menus.champion_stats(id)["nightmare_clears"] == 2, "Nightmare clears counted")
	ui.menus.champion_tab = "gameplan"
	ui.free()
	completed = true
