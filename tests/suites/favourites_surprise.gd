extends "res://tests/suite.gd"
# Favourite champions and "Surprise me" (Thomas, 2026-12-25): src/progression/favourites.gd, src/progression/surprise.gd,
# src/ui/fav_heart.gd and src/ui/surprise_panel.gd.
const Favourites = preload("res://src/progression/favourites.gd")
const Surprise = preload("res://src/progression/surprise.gd")
const Progression = preload("res://src/progression/progression.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")
const Validator = preload("res://src/content/validator.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const Rng = preload("res://src/engine/rng.gd")
const VEYRA = "base:champ_veyra"

func _named(from, called):
	return from.find_child(called, true, false)

func _fresh(called):
	var ui = make_ui(12)
	ui.saves.save(called, ui.saves.new_profile(called))
	ui.use_profile(called)
	ui.saves.delete_run(ui.PROFILE)
	return ui

# A profile that has played before.
func _played(called):
	var ui = _fresh(called)
	ui.profile["adventures"]["started"] = 3
	return ui

func test_favourites_stand_first():
	var p = {}
	check(Favourites.first(p, ["a", "b", "c"]) == ["a", "b", "c"], "no favourites: the list as it was")
	check(Favourites.toggle(p, "c") and Favourites.toggle(p, "b"), "marked")
	check(Favourites.first(p, ["a", "b", "c", "d"]) == ["b", "c", "a", "d"], "favourites first, both parts in the list's own order")
	check(Favourites.first(p, ["a", "d"]) == ["a", "d"], "a favourite the list doesn't hold is not added")
	check(not Favourites.toggle(p, "c") and p["favourites"] == ["b"], "pressed again: no favourite any more")
	completed = true

func test_the_champion_list_shows_them_first():
	var ui = _fresh("favourites_list")
	var all = ui.menus.shown_champions(ui.menus.roster_order(ui.db.champions.keys()))
	var liked = [all[40], all[7]]
	for id in liked:
		Favourites.toggle(ui.profile, id)
	var now = ui.menus.shown_champions(ui.menus.roster_order(ui.db.champions.keys()))
	check(now.slice(0, 2) == [all[7], all[40]] and now.size() == all.size(), "the two favourites open the list: %s" % [now.slice(0, 3)])
	ui.menus.champion_query = str(ui.db.champions[all[7]]["name"])
	check(ui.menus.shown_champions(ui.menus.roster_order(ui.db.champions.keys()))[0] == all[7], "a search still filters")
	ui.menus.champion_query = ""
	ui.menus.show_roster()
	var words = ui.menus.roster_grid.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(words.has("YOUR FAVOURITES") and words.has("EVERY OTHER CHAMPION"), "both parts have their heading")
	ui.profile["favourites"] = []
	ui.menus.show_roster()
	words = ui.menus.roster_grid.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(not words.has("YOUR FAVOURITES") and not words.has("EVERY OTHER CHAMPION"), "no favourites: no headings")
	completed = true

func test_the_heart_marks_and_saves():
	var ui = _fresh("favourites_heart")
	ui.menus.champion_tab = "relics"
	ui.menus.show_champions(VEYRA)
	var heart = _named(ui.screen_root, "FavouriteHeart")
	check(heart != null, "the champion's page has the heart")
	heart.flip()
	check(Favourites.has(ui.profile, VEYRA) and heart.marked(), "pressed: a favourite")
	check(Favourites.has(ui.saves.load_profile(ui.PROFILE), VEYRA), "kept in the save file")
	heart.flip()
	check(not Favourites.has(ui.profile, VEYRA), "pressed again: not any more")
	ui.menus.champion_tab = "showroom"
	ui.menus.show_champions(VEYRA)
	check(_named(ui.screen_root, "FavouriteHeart") != null, "the showroom has it too")
	completed = true

# On phones buttons in a list pass a press on (to scroll); the heart must not, or its portrait would open too.
func test_a_tap_on_the_heart_leaves_the_portrait_alone():
	var touch = TouchInput.new()
	touch.enabled = true
	var list = ScrollContainer.new()
	var portrait = Button.new()
	var heart = Button.new()
	list.add_child(portrait)
	portrait.add_child(heart)
	touch.adapt(portrait)
	touch.adapt(heart)
	check(portrait.mouse_filter == Control.MOUSE_FILTER_PASS and heart.mouse_filter == Control.MOUSE_FILTER_STOP, "only the portrait passes its press on")
	list.free()
	touch.free()
	completed = true

func test_favourites_travel_with_the_save():
	check(SaveTransfer.PROFILE_LISTS.has("favourites"), "an imported save's favourites are checked as a list")
	completed = true

func test_what_suits_a_champion():
	check(Surprise.suits({"difficulty": 1}, 0, 1) and not Surprise.suits({"difficulty": 4}, 0, 1), "a new champion gets the easiest roads")
	check(Surprise.suits({"difficulty": 6}, 3, 10) and not Surprise.suits({"difficulty": 1}, 3, 10), "three stars: neither the hardest nor the easiest")
	check(not Surprise.suits({"difficulty": 8, "nightmare": true}, 5, 50) and not Surprise.suits({"difficulty": 8, "nightmare": true}, 6, 20), "no Nightmare before six stars and level 30")
	check(Surprise.suits({"difficulty": 8, "nightmare": true}, 6, 30) and Surprise.suits({"difficulty": 7}, 6, 50), "a finished champion meets both")
	completed = true

func test_picks_can_be_played():
	var ui = _fresh("surprise_picks")
	check(not Surprise.ready(ui.db, ui.progression), "not offered before the first adventure")
	ui.profile["adventures"]["started"] = 1
	check(Surprise.ready(ui.db, ui.progression), "offered from then on")
	var rng = Rng.new(5)
	var last = {}
	var who = {}
	var worn = {}
	ui.profile["last_champion"] = VEYRA
	for i in range(60):
		var p = Surprise.pick(ui.db, ui.progression, rng, last)
		if not ui.progression.is_unlocked(p["champion"]) or ui.progression.why_adventure_locked(p["adventure"]) != "" \
				or not ui.db.adventure_champions(ui.db.adventures[p["adventure"]]).has(p["champion"]) or not ui.progression.constellations_for(p["champion"]).has(p["set"]):
			check(false, "a pick can be played: %s" % [p])
		if p["champion"] == VEYRA or p["champion"] == last.get("champion", ""):
			check(false, "neither the champion played last nor the one just shown: %s" % [p])
		who[p["champion"]] = true
		worn[StarSets.number(ui.db, p["set"])] = true
		last = p
	check(who.size() > 5 and worn.has(1) and worn.has(2) and worn.has(3), "many champions and all three star sets come up: %d, %s" % [who.size(), worn.keys()])
	completed = true

func test_setting_out_on_a_pick():
	var ui = _played("surprise_start")
	var champ = "base:champ_ysolde" if ui.progression.is_unlocked("base:champ_ysolde") else VEYRA
	var own = ui.progression.active_constellation(champ)
	var spare = ui.progression.constellations_for(champ).filter(func(c): return StarSets.number(ui.db, c) == 2)[0]
	var road = Surprise.roads(ui.db, ui.progression, champ)[0]
	var usual = AdventureRun.new(ui.db)
	usual.start(road, champ, 5, ui.progression.start_bonuses(champ), ui.progression.equipped_relics(champ))
	check(ui.start_surprise({"champion": champ, "set": spare, "adventure": road}), "the run starts")
	check(ui.run.state["champion_id"] == champ and ui.run.state["adventure"] == road and ui.run.state["star_set"].get("id", "") == spare, "with the champion, the road and the star set of the pick")
	check(ui.progression.active_constellation(champ) == own, "the champion keeps the star set you chose for it")
	var pay = Surprise.pay(ui.progression.economy())
	check(int(ui.run.state["gold"]) >= int(usual.state["gold"]) + int(pay["gold"]), "the extra gold is in the purse: %s, %s" % [ui.run.state["gold"], usual.state["gold"]])
	check(Surprise.xp_percent(ui.saves.load_run(ui.PROFILE)) == int(pay["xp_percent"]), "the bonus is in the saved run")
	check(ui.profile["last_champion"] == champ, "it is the champion played last")
	var going = ui.run
	check(not ui.start_surprise({"champion": VEYRA, "set": "", "adventure": road}) and ui.run == going, "not over a run in progress")
	ui.saves.delete_run(ui.PROFILE)
	completed = true

func test_the_bonus_pays_more_xp():
	var ui = _played("surprise_pay")
	var state = {"adventure": "base:adv_ashen_road", "champion_id": VEYRA, "status": "won", "stats": {"wins": 5}, "seed": 3}
	var plain = Progression.new(ui.db, ui.saves.new_profile("a")).apply_run(state.duplicate(true))
	var lucky = state.duplicate(true)
	lucky["gold"] = 10
	Surprise.mark(lucky, {"gold": 50, "xp_percent": 25})
	check(lucky["gold"] == 60, "the gold is added to the purse")
	var paid = Progression.new(ui.db, ui.saves.new_profile("b")).apply_run(lucky)
	check(paid["xp"] == int(round(plain["xp"] * 1.25)) and paid["surprise_bonus"] == 25 and not plain.has("surprise_bonus"), "25%% more XP: %s, %s" % [plain["xp"], paid["xp"]])
	check(Surprise.pay({}) == Surprise.DEFAULT_PAY and Surprise.pay({"surprise": {"gold": 0}}) == {"gold": 0, "xp_percent": 25}, "the reward profile can change it")
	check(Surprise.pay_text({"gold": 0, "xp_percent": 25}) == "25% more champion XP", "and only what is paid is said")
	completed = true

func test_the_reward_profile_is_checked():
	var v = Validator.new(db)
	var eco = db.economy["base:economy_normal"].duplicate(true)
	check(v.validate("economy", eco).is_empty() and eco["surprise"] == {"gold": 50, "xp_percent": 25}, "the game's own bonus is fine: " + str(v.validate("economy", eco)))
	eco["surprise"] = {"gold": -1}
	check(not v.validate("economy", eco).is_empty(), "no negative bonus")
	eco["surprise"] = {"gems": 5}
	check(not v.validate("economy", eco).is_empty(), "only gold and xp_percent")
	completed = true

func test_the_panel_deals_three_cards():
	var ui = _played("surprise_panel")
	ui.menus.show_menu()
	check(_named(ui.screen_root, "SurpriseMe") != null, "the button stands beside PLAY")
	ui.open_surprise()
	var panel = ui.surprise_panel
	check(panel.is_open() and _named(panel.shade, "SurpriseChampion").title != "?" and _named(panel.shade, "SurpriseAdventure").title != "?", "three cards face up (no motion outside the screen)")
	check(_named(panel.shade, "SurpriseWords").text != "" and _named(panel.shade, "SurpriseBonus").text.contains("25%"), "how the set plays, and the bonus")
	var before = panel.choice
	_named(panel.shade, "SurpriseAgain").pressed.emit()
	check(panel.choice["champion"] != before["champion"], "PICK AGAIN deals another champion")
	for c in ui.db.champions:   # every star set has its picture and words
		for s in ui.progression.constellations_for(c):
			if StarSets.number(ui.db, s) > 0 and panel.set_picture(c, s) == "":
				check(false, "%s has a picture" % s)
	var pick = panel.choice
	_named(panel.shade, "SurpriseGo").pressed.emit()
	check(not panel.is_open() and ui.run != null and ui.run.state["champion_id"] == pick["champion"] and ui.run.state["adventure"] == pick["adventure"], "SET OUT plays what the cards show")
	var busy = _played("surprise_panel")   # (a fresh start: the page before a redraw stays in the tree here)
	busy.saves.save_run(busy.PROFILE, ui.run.state)
	busy.menus.show_menu()
	check(_named(busy.screen_root, "SurpriseMe") == null and _named(busy.screen_root, "HomeTilePlay") != null, "no button while an adventure is going")
	busy.saves.delete_run(busy.PROFILE)
	completed = true
