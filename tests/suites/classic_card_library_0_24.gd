extends "res://tests/suite.gd"
# C. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ard library (0.24)
const CardLibrary = preload("res://src/content/card_library.gd")
const BatchSim = preload("res://src/sim/batch_sim.gd")
const DeckRules = preload("res://src/content/deck_rules.gd")
const MatchHistory = preload("res://src/progression/match_history.gd")
const HistoryScreen = preload("res://src/ui/history_screen.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Sound = preload("res://src/ui/sound.gd")
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Tournament = preload("res://src/sim/tournament.gd")

func test_card_library_filters_and_groups():
	var d = runner.bundled_db()
	var lib = CardLibrary.new(d)
	check(CardLibrary.clean_region("Placeholder: Crimson Reach") == "Crimson Reach", "placeholder prefix is dropped")
	check(lib.region_of("base:veyra") == "Crimson Reach", "a champion card takes its champion's region")
	check(lib.region_of("base:oren_2") == "Thornwild", "level-up forms share it")
	check(lib.region_of("base:mask_carver") == "Thornwild", "starter deck cards share it")
	d.cards["base:spark"]["region"] = "Testland"
	check(lib.region_of("base:spark") == "Testland", "a card's own region wins")
	d.cards["base:spark"].erase("region")
	check(lib.rarity_of("base:veyra") == "champion" and lib.rarity_of("astra_rev:rev_architect") == "rare", "rarity: champion cards, then the card's own")
	check(lib.rarity_of("base:spark") == "common", "rarity defaults to common")
	check(lib.set_of("astra_rev:rev_architect") == "astra_rev" and lib.set_ids()[0] == "base", "sets come from pack ids, base first")
	var all = lib.filtered({})
	check(all.size() == d.content_card_ids().size(), "no filters shows every card")
	var cheap = lib.filtered({"costs": [0, 1]})
	check(not cheap.is_empty() and cheap.all(func(id): return int(d.cards[id]["cost"]) <= 1), "cost filter")
	var big = lib.filtered({"costs": [7]})
	check(big.all(func(id): return int(d.cards[id]["cost"]) >= 7), "7+ bucket")
	var spells = lib.filtered({"kinds": ["spell"], "sets": ["base"]})
	check(not spells.is_empty() and spells.all(func(id): return d.cards[id]["type"] == "spell" and id.begins_with("base:")), "type and set filters combine")
	var tough = lib.filtered({"keyword": "tough"})
	check(not tough.is_empty() and tough.all(func(id): return d.cards[id].get("keywords", []).has("tough")), "keyword filter")
	var tokens = lib.filtered({"collectible": "other"})
	check(not tokens.is_empty() and tokens.all(func(id): return d.cards[id].get("token", false)), "tokens only")
	check(lib.filtered({"collectible": "collectible"}).size() + tokens.size() == all.size(), "collectible and tokens split the library")
	check(lib.filtered({"text": "ashmask"}).has("base:oren"), "search finds names")
	check(lib.filtered({"text": "TOUGH"}).size() >= tough.size(), "search finds keyword names, any case")
	check(lib.filtered({"regions": ["Thornwild"]}).has("base:oren"), "region filter")
	var groups = lib.grouped(all, "kind")
	check(groups[0][0] == "Champions" and groups.size() == 5, "grouped by type, champions first")
	var by_cost = lib.grouped(all, "cost")
	check(by_cost[0][0] == "0 mana" and by_cost[-1][0] == "7+ mana", "grouped by cost")
	var by_region = lib.grouped(all, "region")
	check(by_region[-1][0] == CardLibrary.NEUTRAL, "Neutral comes last")
	var n = 0
	for grp in by_region:
		n += grp[1].size()
	check(n == all.size(), "every card is in one group")
	completed = true

func test_cards_screen():
	var ui = runner.make_studio_ui("cards")
	ui.show_cards()
	var cs = ui.cards_ui
	check(ui.screen == "cards" and not cs.shown_ids.is_empty(), "the library opens with cards")
	var before = cs.shown_ids.size()
	cs.toggle("kinds", "spell")
	# The list shows at most MAX_SHOWN cards, so with a big library the filtered list can be just as long.
	check((cs.shown_ids.size() < before or before >= cs.MAX_SHOWN) and cs.shown_ids.all(func(id): return ui.db.cards[id]["type"] == "spell"), "type chip filters")
	cs.toggle("kinds", "spell")
	check(cs.shown_ids.size() == before, "a second click removes it")
	cs.set_text("zzzz no such card")
	check(cs.shown_ids.is_empty(), "nothing matches")
	cs.clear_filters()
	cs.set_group("cost")
	cs.set_size(240)
	check(cs.shown_ids.size() == before and cs.card_w == 240, "group and size change the view only")
	cs.open("base:oren")
	check(cs.opened == "base:oren", "details open")
	cs.close()
	check(cs.opened == "", "details close")
	ui.menus.show_menu()
	completed = true

func test_hover_preview_with_keyword_boxes():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	ui.game.players[0]["hand"].append("base:troll")
	ui._refresh()
	var found = null
	for w in ui._all_card_widgets(ui.screen_root):
		if w.info.get("id", "") == "base:troll":
			found = w
	check(found != null and found.info.get("keyword_ids", []).has("regeneration"), "hand cards carry their keyword ids")
	ui._show_inspect(ui.CardView.details(ui.game, 0, "base:troll"), found, found.info)
	check(ui.inspect_panel.visible, "the hover panel shows")
	var previews = ui._all_card_widgets(ui.inspect_panel)
	# Realmsworn 2.0: a hand card lifts and grows itself, so the panel holds no second copy (board cards still get one)
	check(previews.is_empty(), "a lifted hand card is not shown twice")
	check(not ui.inspect_label.text.contains(ui.CardView.face(ui.db, "base:troll")), "the details leave out what the card face says")
	var texts = []
	for l in runner._labels(ui.inspect_panel):
		texts.append(l.text)
	var all_text = "\n".join(PackedStringArray(texts))
	check(all_text.contains("REGENERATION"), "and a box for its keyword")
	check(not ui.inspect_label.text.contains("Regeneration:"), "the details do not repeat the keyword")
	ui._hide_inspect()
	check(not ui.inspect_panel.visible, "it hides again")
	ui.free()
	completed = true

func test_play_local_setup():
	var ui = runner.make_studio_ui("local")
	ui.menus.show_battles()
	var lc = ui.menus.local
	check(ui.screen == "battles" and lc != null, "Play local is the first Battles tab")
	var offered = lc.deck_ids()
	check(not offered.is_empty() and offered.all(func(id): return not lc.champions_in(id).is_empty()), "decks with champions are offered")
	lc.show_all = true
	check(lc.deck_ids().size() >= offered.size(), "Show all decks adds the rest")
	lc.show_all = false
	check(lc.deck_ids("ashmask") == ["base:starter_oren"], "deck search")
	var a = lc.build_config(77)
	var b = lc.build_config(77)
	check(a == b and ui.db.decks.has(a["player"]["deck"]) and ui.db.decks.has(a["enemy"]["deck"]), "random decks come from the seed")
	lc.pick_deck(0, "base:starter_oren")
	lc.pick_deck(1, "base:starter_brisa")
	lc.set_level("hard")
	lc.style = "aggressive"
	var cfg = lc.build_config(5)
	check(cfg["player"]["deck"] == "base:starter_oren" and cfg["enemy"]["deck"] == "base:starter_brisa", "picked decks are used")
	check(cfg["enemy"]["ai_level"] == "hard" and cfg["enemy"]["personality"] == "aggressive" and not cfg["hotseat"], "bot level and style")
	lc.random_seed = false
	lc.seed_value = 42
	lc.start()
	check(ui.screen == "combat" and ui.seed_used == 42 and ui.ai_enabled and ui.ai.difficulty == "hard" and ui.ai.personality == "aggressive", "the battle starts vs the bot")
	check(ui.intro.is_empty(), "the vs splash is only shown in the running game")
	var wins = ui.profile["wins"]
	ui.menus.show_battles()
	lc.set_mode("hotseat")
	lc.start()
	check(not ui.ai_enabled, "hotseat: both sides are yours")
	var bot = AIPlayer.new("aggressive")
	var steps = 0
	while ui.game.phase != "over" and steps < 3000:
		steps += 1
		var p = ui.game.priority if ui.game.phase != "mulligan" else (0 if not ui.game.players[0]["mulligan_done"] else 1)
		ui._do(bot.choose(ui.game, p))
	check(ui.game.phase == "over" and ui.profile["wins"] == wins, "a hotseat game does not change your win record")
	completed = true

func test_batch_simulation():
	var db = CardDB.new()
	db.load_pack("res://content/base")
	var a = {"deck": "base:starter_oren", "level": "normal", "style": "aggressive"}
	var b = {"deck": "base:starter_brisa", "level": "easy", "style": "midrange"}
	var sim = BatchSim.new(db)
	sim.add_matchup(a, b, 6, 11)
	check(sim.total_games() == 6 and sim.games_done() == 0 and not sim.is_done(), "a matchup is queued")
	var frames = 0
	while not sim.step(5) and frames < 5000:
		frames += 1
	check(sim.is_done() and sim.games_done() == 6, "step() plays everything a few ms at a time")
	var st = sim.stats()
	check(st["games"] == 6 and st["wins"][0] + st["wins"][1] + st["draws"] == 6, "every game is a win or a draw")
	check(is_equal_approx(st["win_rate"][0], st["wins"][0] / 6.0) and st["avg_rounds"] >= 1.0, "win rate and rounds")
	var r = sim.matchups[0]["results"]
	check(r[0]["a_seat"] == 0 and r[1]["a_seat"] == 1 and r[2]["a_seat"] == 0, "seats swap every other game")
	check(r[0]["seed"] == 11 and r[5]["seed"] == 16, "seeds count up from the first seed")
	var loser_hit = true
	for x in r:
		# a win is the loser's whole Nexus (20) in damage, or the loser running out of cards
		if x["winner"] >= 0 and x["damage"][x["winner"]] < 20 and not x["decked"][1 - x["winner"]]:
			loser_hit = false
	check(loser_hit, "the winner dealt the loser's whole Nexus (20) in damage, or the loser ran out of cards")
	check(st["avg_played"][0] > 0 and st["avg_played"][1] > 0, "cards played are counted for both sides")
	var cards = sim.card_stats(0)
	check(not cards.is_empty() and cards.all(func(c): return db.cards.has(c["id"]) and c["wins"] <= c["games"] and c["games"] <= 6), "card stats use base card ids")
	# Same settings, same results.
	var again = BatchSim.new(db)
	again.add_matchup(a, b, 6, 11)
	again.run_all()
	var same = true
	for i in range(6):
		if again.matchups[0]["results"][i]["winner"] != r[i]["winner"] or again.matchups[0]["results"][i]["rounds"] != r[i]["rounds"]:
			same = false
	check(same, "seeded games repeat exactly")
	# Two matchups: totals and per-matchup stats.
	var two = BatchSim.new(db)
	two.add_matchup(a, b, 2, 1)
	two.add_matchup(a, {"deck": "base:starter_veyra", "level": "easy", "style": "midrange"}, 3, 1, 12)
	two.run_all()
	check(two.stats(0)["games"] == 2 and two.stats(1)["games"] == 3 and two.stats()["games"] == 5, "stats per matchup and overall")
	# a win takes 12 Nexus damage, or a long game ends on an empty deck (starting decks hold 20 cards)
	check(two.matchups[1]["results"].all(func(x): return x["winner"] < 0 or x["damage"][x["winner"]] >= 12 or x["rounds"] >= 14), "the Nexus setting is used")
	check(two.matchups[1]["results"].any(func(x): return x["winner"] >= 0 and x["damage"][x["winner"]] == 12), "a 12-Nexus win")
	completed = true

func test_simulation_screen():
	var ui = runner.make_studio_ui("sim")
	ui.menus.battles_tab = "sim"
	ui.menus.show_battles()
	var sc = ui.menus.sim_screen
	check(ui.screen == "battles" and sc != null, "Simulation is a Battles tab")
	var ids = sc.deck_ids()
	check(ids.size() >= 2 and sc.sides[0]["deck"] == ids[0] and sc.sides[1]["deck"] == ids[1], "two decks are picked to start")
	check(sc.progress_text() == "", "nothing run yet")
	sc.sides[0]["deck"] = "base:starter_oren"
	sc.sides[1]["deck"] = "base:starter_kael"
	sc.set_level(1, "easy")
	sc.games = 4
	sc.first_seed = 3
	sc.run()
	check(not sc.running and sc.sim.games_done() == 4 and sc.progress_text() == "4 games played", "Run plays the games")
	check(sc.sim.matchups[0]["b"]["level"] == "easy" and sc.sim.matchups[0]["first_seed"] == 3, "the settings are used")
	check(ui.render_count > 0 and ui.screen == "battles", "results are shown")
	sc.set_results_tab("cards")
	sc.set_card_side(1)
	check(sc.results_tab == "cards" and sc.card_side == 1, "card results for either side")
	sc.set_view("all")
	sc.games = 1
	sc.run()
	check(sc.sim.matchups.size() == ids.size() and sc.sim.games_done() == ids.size(), "All decks plays Side 1 against every deck")
	var rows = sc.matchup_rows()
	check(rows.size() == ids.size(), "one row per opponent")
	var sorted = true
	for i in range(1, rows.size()):
		if rows[i]["win_rate"] < rows[i - 1]["win_rate"]:
			sorted = false
	check(sorted, "worst matchups first")
	sc.set_results_tab("results")
	check(sc.win_bar(sc.sim.stats()).get_child_count() >= 1, "the win bar has a part per outcome")
	completed = true

func test_deck_rules():
	var db = CardDB.new()
	db.load_pack("res://content/base")
	var r = DeckRules.new(db)
	check(r.size() == 0 and r.pool().size() > 50, "an empty deck and a card pool")
	check(not r.pool().has("base:veyra_2") and r.pool().has("base:veyra"), "levelled forms and tokens stay out of the pool")
	check(r.add("base:recruit") and r.add("base:recruit") and r.add("base:recruit") and not r.add("base:recruit"), "up to 3 copies")
	check(r.why_not("base:recruit") == "Up to 3 copies of a card.", "the reason is given")
	check(not r.add("base:veyra_2") and r.why_not("nope") != "", "tokens and unknown cards can't be added")
	var champs = 0
	for id in r.pool():
		if db.cards[id].get("champion", false):
			for i in range(3):
				if r.add(id):
					champs += 1
	check(champs == 6 and r.champion_count() == 6, "up to 6 champion cards")
	check(r.rows()[0]["id"] != "base:recruit" and db.cards[r.rows()[0]["id"]].get("champion", false), "champions are listed first")
	var curve = r.curve()
	var total = 0
	for n in curve:
		total += n
	check(curve.size() == 8 and total == r.size() and curve[int(db.cards["base:recruit"]["cost"])] >= 3, "mana curve")
	check(r.remove("base:recruit") and r.copies("base:recruit") == 2 and not r.remove("base:spark"), "remove a copy")
	check(r.notes().has("%d of 40 cards." % r.size()), "notes say how far from 40")
	r.add("base:spark")
	r.add("base:spark")
	check(r.size() == 10 and r.main_champion() != "" and r.can_save(), "a main champion, and it can be saved at 10+ cards")
	r.deck["name"] = "  "
	check(not r.can_save(), "a deck needs a name")
	r.deck["name"] = "Test"
	var code = DeckRules.export_code(r.deck)
	check(code.begins_with("POCDECK1."), "deck code")
	var back = DeckRules.new(db).import_code(code)
	check(back.has("deck") and back["deck"]["cards"] == r.deck["cards"] and back["deck"]["name"] == "Test" and back["dropped"] == 0, "the code reads back")
	var bad = {"name": "Bad", "cards": {"base:recruit": 9, "nope:card": 2, "base:veyra_2": 1, "base:spark": "x"}}
	var odd = DeckRules.new(db).import_code(DeckRules.CODE_PREFIX + Marshalls.utf8_to_base64(JSON.stringify(bad)))
	check(odd.has("deck") and odd["deck"]["cards"] == {"base:recruit": 3} and odd["dropped"] == 3, "imported codes are checked: unknown cards dropped, copies capped")
	check(DeckRules.new(db).import_code("hello").has("error") and DeckRules.new(db).import_code("POCDECK1.!!!!").has("error"), "bad codes are refused")
	completed = true

func test_deckbuilder_screen():
	var ui = runner.make_studio_ui("decks")
	ui.show_cards()
	ui.cards_ui.set_tab("decks")
	var d = ui.cards_ui.decks
	check(ui.screen == "cards" and d != null and d.my_deck_ids().is_empty(), "the Deckbuilder tab starts with no decks of your own")
	d.new_deck()
	check(d.is_new and d.rules.size() == 0 and not d.pool_ids.is_empty(), "a new deck opens the editor with the card pool")
	d.filters["kinds"] = ["champion"]
	d.refresh()
	check(d.pool_ids.all(func(id): return ui.db.cards[id].get("champion", false)), "the pool filters by type")
	d.add_card("base:oren")
	d.add_card("base:oren")
	d.filters = {"text": "", "costs": [], "kinds": []}
	for id in ["base:recruit", "base:shieldbearer", "base:spark", "base:troll"]:
		for i in range(4):
			d.add_card(id)
	check(d.rules.size() == 14 and d.note == "Up to 3 copies of a card.", "adding cards, with the limit shown")
	d.rules.deck["name"] = "My Test Deck"
	check(d.save() and d.my_deck_ids().size() == 1 and not d.is_new, "the deck is saved to your pack")
	var id = d.my_deck_ids()[0]
	check(id.begins_with("custom:") and ui.db.decks.has(id) and ui.db.decks[id]["cards"]["base:oren"] == 2, "and loaded into the game")
	check(d.note.begins_with("Saved.") and d.note.contains("14 of 40 cards."), "the save says what is left")
	d.remove_card("base:oren")
	d.save()
	check(ui.db.decks[id]["cards"]["base:oren"] == 1 and d.my_deck_ids().size() == 1, "editing saves over the same deck")
	d.export_deck()
	var code = d.code
	d.close_editor()
	check(d.editing == "" and d.rules == null, "Done goes back to the list")
	d.import_text = code
	d.import_deck()
	check(d.is_new and d.rules.deck["cards"] == ui.db.decks[id]["cards"], "a deck code opens as a new deck")
	d.close_editor()
	d.duplicate_deck(id)
	check(d.my_deck_ids().size() == 2, "copy a deck")
	d.copy_deck("base:starter_oren")
	check(d.is_new and d.rules.deck["cards"] == ui.db.decks["base:starter_oren"]["cards"], "start from any deck")
	d.close_editor()
	d.delete_deck(id)
	check(d.my_deck_ids().size() == 2 and d.confirm_delete == id, "delete asks once")
	d.delete_deck(id)
	check(d.my_deck_ids().size() == 1 and not ui.db.decks.has(id), "then deletes")
	var lc = load("res://src/ui/local_screen.gd").new(ui)
	check(lc.deck_ids().has(d.my_deck_ids()[0]), "your decks can be played in Play local")
	d.new_deck()
	d.add_card("base:recruit")
	check(not d.save() and d.my_deck_ids().size() == 1, "a deck under 10 cards isn't saved")
	d.close_editor()
	for x in d.my_deck_ids():
		d.model().delete("decks", x)
	d.model().save_pack()
	completed = true

func test_match_history_and_replays():
	var ui = runner.make_studio_ui("history")
	ui.history.clear()
	ui.menus.show_battles()
	var lc = ui.menus.local
	lc.set_mode("bot")
	lc.pick_deck(0, "base:starter_oren")
	lc.pick_deck(1, "base:starter_brisa")
	lc.random_seed = false
	lc.seed_value = 31
	lc.start()
	var bot = AIPlayer.new("aggressive", "normal")
	check(runner._finish_battle(ui, bot), "a Play local battle is played to the end")
	check(ui.history.matches.size() == 1, "the finished battle is recorded once")
	var m = ui.history.matches[0]
	check(m["kind"] == "local" and m["seed"] == 31 and m["winner"] == ui.game.winner and m["rounds"] == ui.game.round_num, "kind, seed, winner and rounds")
	check(m["sides"][0]["deck"] == "base:starter_oren" and m["sides"][1]["deck"] == "base:starter_brisa" and m["sides"][0]["champions"].has("base:oren"), "decks and champions")
	check(m["actions"] == ui.game.history and m["you"] == 0, "every action is kept")
	ui._advance()
	check(ui.history.matches.size() == 1, "refreshing a finished battle does not record it again")
	var winner = ui.game.winner
	var rounds = ui.game.round_num
	# Watch it again.
	check(ui.watch_match(m) and ui.watching and ui.replay_queue.size() == m["actions"].size(), "Watch starts a playback of every action")
	check(ui._primary()[0] == "WATCHING" and ui.can_skip(), "the battle can't be played while watching, Skip is on")
	var steps = ui.game.history.size()
	ui._do({"type": "pass", "player": 0})
	check(ui.game.history.size() == steps, "your clicks do nothing during a replay")
	ui.replay_step()
	check(ui.game.history.size() == steps + 1, "one step at a time")
	ui.skip()
	check(ui.game.phase == "over" and ui.game.winner == winner and ui.game.round_num == rounds, "the replay ends the same way")
	check(ui._primary()[0] == "HISTORY" and ui.history.matches.size() == 1, "a replay isn't recorded; the ring goes back to the history")
	# Hotseat and a set battle.
	ui.menus.show_battles()
	lc.set_mode("hotseat")
	lc.seed_value = 32
	lc.start()
	runner._finish_battle(ui, bot)
	var hs = ui.history.matches[0]
	check(hs["kind"] == "hotseat" and hs["you"] == -1 and MatchHistory.result_of(hs) in ["p1", "p2", "draw"], "hotseat games say which player won")
	ui.start_game("base:enc_hours", 5)
	runner._finish_battle(ui, bot)
	check(ui.history.matches[0]["kind"] == "set" and ui.history.matches.size() == 3, "set battles are recorded")
	# Filters and totals.
	var h = ui.history
	check(h.filtered("base:starter_brisa").size() == 2 and h.filtered("", "", "hotseat").size() == 1, "filter by deck and kind")
	var st = MatchHistory.stats(h.matches)
	check(st["games"] == 3 and st["win"] + st["loss"] + st["draw"] <= 3 and h.filtered("", "win").size() == st["win"], "totals and the result filter")
	check(h.decks_seen().any(func(d): return d[0] == "base:starter_oren"), "decks seen for the deck filter")
	# Saved per profile, newest first, at most 50.
	var again = MatchHistory.new(ui.saves, ui.PROFILE)
	check(again.matches.size() == 3 and again.matches[0]["kind"] == "set" and again.matches[2]["actions"].size() == m["actions"].size(), "the history is saved")
	ui.watch_match(again.matches[2])
	ui.skip()
	check(ui.game.phase == "over" and ui.game.winner == winner and ui.game.round_num == rounds, "a battle loaded from the save plays back the same")
	for i in range(55):
		again.add({"winner": 0, "kind": "custom", "sides": [], "time": i})
	check(again.matches.size() == 50 and again.matches[0]["time"] == 54, "only the newest 50 are kept")
	# The screen.
	ui.menus.battles_tab = "history"
	ui.menus.show_battles()
	var hsc = ui.menus.history_screen
	check(hsc.shown.size() == 3, "the History tab lists the battles")
	hsc.set_result("loss")
	check(hsc.shown.all(func(x): return MatchHistory.result_of(x) == "loss"), "the result filter")
	hsc.set_result("")
	hsc.watch(hsc.shown[1])
	check(ui.watching and ui.screen == "combat", "Watch from the list")
	ui.show_history()
	hsc.clear()
	check(ui.history.matches.size() == 3 and hsc.confirm_clear, "Clear asks first")
	hsc.clear()
	check(ui.history.matches.is_empty() and hsc.shown.is_empty(), "then clears")
	check(HistoryScreen.result_text({"winner": 0, "you": 0}) == "VICTORY" and HistoryScreen.result_text({"winner": 1, "you": -1}) == "P2 WON", "result labels")
	completed = true

func test_playback_controls():
	var ui = runner.make_studio_ui("playback")
	ui.profile["settings"]["enemy_pace"] = "normal"
	ui.profile["settings"]["effects"] = "full"
	ui.profile["settings"]["muted"] = false
	ui.start_game("base:enc_hours", 7)
	check(ui.playback_speed() == "normal" and is_equal_approx(ui.playback_delay(), 0.6), "normal speed")
	var seen = []
	for i in range(4):
		ui.cycle_speed()
		seen.append(ui.playback_speed())
	check(seen == ["fast", "instant", "slow", "normal"], "Speed cycles fast, instant, slow, normal")
	ui.cycle_effects()
	check(ui.effects_level() == "reduced" and ui.profile["settings"]["effects"] == "reduced", "effects: reduced")
	ui.cycle_effects()
	check(ui.effects_level() == "off", "effects: off")
	var holder = Control.new()
	ui._float_number(holder, "-3", Color.RED)
	check(holder.get_child_count() == 0, "no floating numbers with effects off")
	holder.free()
	ui.cycle_effects()
	check(ui.effects_level() == "full", "back to full")
	ui.toggle_sound()
	check(not ui.sound_on() and ui.sound.sfx_volume == 0 and ui.sound.music_volume == 0, "Sound off mutes effects and music")
	ui.toggle_sound()
	check(ui.sound_on() and ui.sound.sfx_volume > 0, "and back on")
	ui._on_confirm_mulligan()
	check(not ui.can_skip() or ui.game.priority != ui.ME, "nothing to skip on your move")
	ui.profile["settings"]["effects"] = "bogus"
	check(ui.effects_level() == "full", "unknown values fall back")
	ui.profile["settings"]["effects"] = "full"
	ui.save_profile()
	completed = true

func test_drop_in_art_folder():
	var root = "user://test_art"
	var second = "user://test_art_b"
	for r in [root, second]:
		for k in ArtFolder.KINDS:
			if DirAccess.dir_exists_absolute("%s/%s" % [r, k]):
				for f in DirAccess.get_files_at("%s/%s" % [r, k]):
					DirAccess.remove_absolute("%s/%s/%s" % [r, k, f])
	ArtFolder.make_folders(root)
	ArtFolder.make_folders(second)
	ArtFolder.roots_override = [root, second]
	ArtFolder.reset()
	var img = Image.create(8, 10, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.2, 0.2))
	var db = CardDB.new()
	db.load_pack("res://content/base")
	check(db.art_file("base:veyra") == "" and ArtFolder.count()["cards"] == 0, "no pictures: the drawn art stays")
	check(ArtFolder.file_stem("cards", "base:veyra") == "cards/base--veyra", "file names use -- for the colon")
	img.save_png(root + "/cards/base--veyra.png")
	img.save_jpg(second + "/cards/base--veyra.jpg")
	img.save_jpg(second + "/relics/base--relic_whetstone.jpg")
	check(db.art_file("base:veyra") == "", "found pictures are remembered until Reload art")
	ArtFolder.reset()
	check(db.art_file("base:veyra") == root + "/cards/base--veyra.png", "a picture named after the card is used, first folder first")
	var with_item = db.with_item("base:veyra", db.items.keys()[0])
	check(with_item == "" or db.art_file(with_item) == db.art_file("base:veyra"), "cards with items use the same picture")
	check(ArtFolder.find("relics", "base:relic_whetstone").ends_with(".jpg") and ArtFolder.find("powers", "base:power_vanguard") == "", "relics, jpg too")
	var counts = ArtFolder.count()
	check(counts["cards"] == 2 and counts["relics"] == 1 and counts["adventures"] == 0, "Settings counts the pictures")
	check(CardWidget.texture(db.art_file("base:veyra")) != null, "the picture loads as a texture")
	var ui = runner.make_studio_ui("art")
	var info = ui.adventure_ui.power_info("base:relic_whetstone")
	check(info["art_file"] == second + "/relics/base--relic_whetstone.jpg", "relic faces get their picture")
	check(ui._card_info("base:veyra").get("art_file", "") == root + "/cards/base--veyra.png", "card widgets get the picture")
	check(ui._card_info("base:kael").get("art_file", "") == "", "other cards keep the drawn art")
	# card items have their own pictures (0.30): shown as an icon above the item's offer
	var holder = VBoxContainer.new()
	check(ui.adventure_ui.item_icon(holder, "base:item_gale_boots", 72) == null, "no item picture: no icon")
	img.save_jpg(root + "/items/base--item_gale_boots.jpg")
	ArtFolder.reset()
	var icon = ui.adventure_ui.item_icon(holder, "base:item_gale_boots", 72)
	check(icon != null and icon.texture != null and holder.get_child_count() == 1, "item picture shown as an icon")
	check(ArtFolder.count()["items"] == 1, "Settings counts item pictures")
	holder.free()
	ui.menus.show_settings()
	ui.menus.reload_art()
	check(ui.message == "Art reloaded.", "Reload art")
	ArtFolder.roots_override = []
	ArtFolder.reset()
	check(ArtFolder.roots().has("res://art") and ArtFolder.roots().has("user://art"), "the real folders are the project's art and the save folder's art")
	completed = true

func test_sounds_are_made_in_code():
	for name in Sound.NAMES:
		var data = Sound.samples(name)
		var peak = 0.0
		for v in data:
			peak = max(peak, abs(v))
		check(data.size() > 100 and peak > 0.05 and peak <= 1.2, "%s is a real sound within range (peak %.2f)" % [name, peak])
	var wav = Sound.make("summon")
	check(wav.data.size() == Sound.samples("summon").size() * 2 and wav.mix_rate == Sound.RATE, "effects become 16-bit clips")
	var total = Sound.CHORD_SECONDS * Sound.CHORDS.size()
	var step = 1.0 / Sound.MUSIC_RATE
	var jump = abs(Sound.music_sample(total - step) - Sound.music_sample(0.0))
	var usual = abs(Sound.music_sample(5.0) - Sound.music_sample(5.0 - step))
	check(jump < 0.05 and jump <= usual * 4 + 0.01, "the music loop has no click where it wraps (%.4f vs %.4f)" % [jump, usual])
	# The battle screen asks for sounds as things happen (they are only heard in the running game).
	var ui = make_ui(9)
	ui._on_confirm_mulligan()
	check(ui.sound.played.has("draw"), "the mulligan makes a sound")
	ui.game.players[0]["hand"] = ["base:spark"]
	ui.game.players[0]["mana"] = 5
	ui.game.players[0]["spell_mana"] = 0
	check(ui._action_sound({"type": "play", "player": 0, "index": 0}).begins_with("spell"), "a spell sparkles")
	ui.game.players[0]["hand"] = ["base:recruit"]
	check(ui._action_sound({"type": "play", "player": 0, "index": 0}) == "summon", "a unit chimes")
	ui.sound.played.clear()
	ui.game.players[1]["nexus"] -= 3
	ui._refresh()
	check(ui.sound.played.has("nexus"), "Nexus damage booms")
	ui.game.declare_winner(0, "test")
	ui._refresh()
	check(not ui.sound.played.has("victory"), "with music loaded, a win plays the victory stinger instead of the generated chime")
	ui.music_lib = null
	ui.over_sounded = false
	ui._refresh()
	check(ui.sound.played.has("victory"), "without music, a win plays the victory sound")
	var n = ui.sound.played.size()
	ui._refresh()
	check(ui.sound.played.size() == n, "only once")
	ui.free()
	completed = true

func test_tutorial_lessons():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var all = Tutorial.lessons()
	check(all.size() >= 6, "six lessons")
	for l in all:
		check(Tutorial.check(l, d).is_empty(), "lesson %s data is valid: %s" % [l["id"], str(Tutorial.check(l, d))])
	var ui = runner.make_studio_ui("tutorial")
	ui.profile["tutorials"] = {}
	ui.menus.show_tutorials()
	check(ui.screen == "tutorials", "the lesson list opens")
	var bot = AIPlayer.new("aggressive", "hard")
	for l in all:
		ui.start_tutorial(l["id"])
		check(ui.tutorial != null and ui.battle_name.begins_with("Tutorial"), "%s starts" % l["id"])
		if l["battle"].get("auto_keep", false):
			check(ui.game.phase != "mulligan", "%s skips the mulligan" % l["id"])
		var steps = 0
		var seen = {}
		while not ui.tutorial.finished and ui.game.phase != "over" and steps < 2000:
			steps += 1
			seen[ui.tutorial.step] = true
			if ui.tutorial.current().get("wait", "") == "continue":
				ui.on_tutorial_continue()
				continue
			var p = ui.game.priority if ui.game.phase != "mulligan" else 0
			if p != 0 and not ui.game.choices.is_empty():
				p = ui.game.choices[0]["player"]
			ui._do(bot.choose(ui.game, 0))
		ui._refresh()
		if not ui.tutorial.finished:
			print("LESSON ", l["id"], " nexus ", ui.game.players[0]["nexus"], "/", ui.game.players[1]["nexus"], " winner ", ui.game.winner, " log ", ui.game.log_lines.slice(-8))
		check(ui.tutorial.finished, "%s can be finished (step %d of %d, round %d)" % [l["id"], ui.tutorial.step, ui.tutorial.steps().size(), ui.game.round_num])
		check(ui.profile.get("tutorials", {}).has(l["id"]), "%s is marked done" % l["id"])
	check(ui.next_lesson_id() == "", "the last lesson has no next one")
	ui.menus.show_menu()
	completed = true

func test_tutorial_steps_wait_for_the_right_thing():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var l = Tutorial.find("summoning")
	var t = Tutorial.new(l)
	var gm = Combat.new(d, 3)
	gm.setup(Tutorial.battle_config(l))
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	t.update(gm)
	check(t.step == 0 and t.current()["wait"] == "continue", "the first tip waits for Continue")
	t.press_continue(gm)
	check(t.step == 1 and t.current()["wait"] == "play_unit", "then for a unit")
	t.update(gm)
	check(t.step == 1, "nothing happened yet")
	var i = gm.players[0]["hand"].find("base:recruit")
	check(gm.apply({"type": "play", "player": 0, "index": i}), "summon the recruit")
	t.update(gm)
	check(t.step == 2 and t.current()["wait"] == "pass", "a unit moves it on to passing")
	check(gm.apply({"type": "pass", "player": 1}), "the enemy answers")
	check(gm.apply({"type": "pass", "player": 0}), "pass")
	t.update(gm)
	check(t.step >= 3, "passing moves on (and round 2 has begun, so that step is already done)")
	completed = true

func test_battle_animation_plans():
	# a blocked attack where both units die: two lunges, then both fade out after they are struck
	var g = make_game()
	var a = runner.put(g, 0, "base:recruit")
	var b = runner.put(g, 1, "base:recruit")
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	runner.fight(g, a, b)
	var events = g.fx.slice(start)
	check(events.size() == 2 and events[0]["t"] == "strike" and events[0]["src"] == a["uid"] and events[0]["dst"] == b["uid"], "the engine records each strike")
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), events, "full")
	var lunge = runner._fx_find(steps, "lunge", "uid", a["uid"])
	check(lunge != null and lunge["target"] == b["uid"], "the attacker lunges at its blocker")
	check(runner._fx_find(steps, "lunge", "uid", b["uid"]) != null, "the blocker strikes back")
	var death = runner._fx_find(steps, "death", "uid", b["uid"])
	check(death != null and death["card"] == "base:recruit" and death["at"] > lunge["at"] and death["fall"], "the blocker dies after the hit lands")
	check(runner._fx_find(steps, "death", "uid", a["uid"]) != null, "and so does the attacker")
	var reduced = BattleFx.plan(before, BattleFx.snapshot(g), events, "reduced")
	check(runner._fx_find(reduced, "lunge") == null and runner._fx_find(reduced, "death") != null and not runner._fx_find(reduced, "death")["fall"], "reduced: no movement, deaths still fade")
	check(BattleFx.plan(before, BattleFx.snapshot(g), events, "off").is_empty(), "off: nothing")
	check(BattleFx.plan({}, BattleFx.snapshot(g), events, "full").is_empty(), "nothing on the first render of a battle")

	# an unblocked attack: a lunge at the enemy Nexus and a Nexus hit
	g = make_game()
	a = runner.put(g, 0, "base:recruit")
	before = BattleFx.snapshot(g)
	start = g.fx.size()
	runner.fight(g, a)
	steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	check(runner._fx_find(steps, "lunge", "uid", a["uid"]) != null and runner._fx_find(steps, "lunge", "uid", a["uid"])["nexus"] == 1, "lunge at the enemy Nexus")
	var hit = runner._fx_find(steps, "nexus_hit", "side", 1)
	check(hit != null and hit["amount"] == 2 and hit["at"] > 0.0, "the Nexus flashes when the strike lands")

	# a spell: its card is shown, and the unit it hurts flashes
	g = make_game()
	var big = runner.put(g, 1, "base:recruit")
	big["health"] = 3
	before = BattleFx.snapshot(g)
	start = g.fx.size()
	runner.give(g, "base:spark")
	g.priority = 0
	check(runner.play_on(g, big["uid"]), "spark played")
	steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	check(runner._fx_find(steps, "cast", "card", "base:spark") != null, "the cast spell is shown")
	var h = runner._fx_find(steps, "hit", "uid", big["uid"])
	check(h != null and h["amount"] == 1 and h["shake"], "the damaged unit flashes and shakes")
	check(not runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "reduced"), "hit", "uid", big["uid"])["shake"], "reduced: no shake")

	# a new unit flies in from its owner's side
	before = BattleFx.snapshot(g)
	var fresh = runner.put(g, 0, "base:recruit")
	var s = runner._fx_find(BattleFx.plan(before, BattleFx.snapshot(g), [], "full"), "summon", "uid", fresh["uid"])
	check(s != null and s["side"] == 0 and s["fly"], "summon flies in")
	check(BattleFx.duration(steps) > 0.5, "a plan has a length")
	completed = true

func test_battle_animations_on_the_combat_screen():
	var ui = runner.make_studio_ui("fx")
	ui.profile["settings"]["effects"] = "full"
	ui.start_game("base:enc_hours", 7)
	ui._on_confirm_mulligan()
	check(ui.last_fx_plan.is_empty() or ui.fx_before.size() > 0, "first render plans from a fresh snapshot")
	check(ui.nexus_widgets[0] != null and ui.nexus_widgets[1] != null, "both Nexus orbs are known")
	var u = ui.game.summon(0, "base:recruit")
	ui._refresh()
	check(runner._fx_find(ui.last_fx_plan, "summon", "uid", u["uid"]) != null, "a unit that appears is animated in")
	check(ui.unit_widgets.has(u["uid"]) and ui.unit_widgets[u["uid"]].get_parent().get_class() == "Control", "units sit in their own slot")
	var count = 0
	for p in range(2):
		count += ui.game.players[p]["board"].size()
	check(ui.unit_widgets.size() == count, "every unit on the board has a widget")
	ui._refresh()
	check(runner._fx_find(ui.last_fx_plan, "summon") == null, "nothing new, nothing animated")
	# a rebuilt battle (undo) starts clean instead of replaying old events
	var old = ui.game
	ui.game = ui.Combat.new(ui.db, 7)
	ui.game.setup(old.config if "config" in old else {"player": {"cards": ["base:recruit"]}, "enemy": {"cards": ["base:recruit"]}})
	ui._refresh()
	check(ui.last_fx_plan.is_empty() and ui.fx_seen == ui.game.fx.size(), "a new battle object resets the animations")
	ui.profile["settings"]["effects"] = "off"
	ui.game.summon(0, "base:recruit")
	ui._refresh()
	check(ui.last_fx_plan.is_empty(), "effects off: no animations")
	ui.profile["settings"]["effects"] = "full"
	ui.save_profile()
	completed = true

func test_who_goes_first_and_unshuffled_decks():
	var list = ["base:recruit", "base:duelist", "base:moth", "base:troll", "base:brute", "base:ranger", "base:horror", "base:leech"]
	var cfg = {"player": {"cards": list.duplicate(), "no_shuffle": true}, "enemy": {"cards": list.duplicate()}, "first": 1}
	var g = Combat.new(db, 5)
	g.setup(cfg)
	check(g.players[0]["hand"] == list.slice(0, 4) and g.players[0]["deck"] == list.slice(4), "an unshuffled deck is drawn in list order")
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.round_num == 1 and g.priority == 1 and g.players[1]["attack_token"] and not g.players[0]["attack_token"], "first: 1 gives the enemy round 1")
	g.apply({"type": "pass", "player": 1})
	g.apply({"type": "pass", "player": 0})
	check(g.round_num == 2 and g.players[0]["attack_token"] and g.priority == 0, "and it alternates")
	check(g.clone().first_attacker == 1, "look-ahead copies keep it")
	var seen = {}
	for sd in range(1, 30):
		var r = Combat.new(db, sd)
		r.setup({"player": {"cards": list.duplicate()}, "enemy": {"cards": list.duplicate()}, "first": "random"})
		var again = Combat.new(db, sd)
		again.setup({"player": {"cards": list.duplicate()}, "enemy": {"cards": list.duplicate()}, "first": "random"})
		check(r.first_attacker == again.first_attacker, "random first is decided by the seed")
		seen[r.first_attacker] = true
	check(seen.size() == 2, "both sides get to go first across seeds")
	var plain = Combat.new(db, 5)
	plain.setup({"player": {"cards": list.duplicate()}, "enemy": {"cards": list.duplicate()}})
	check(plain.first_attacker == 0, "you go first by default")
	# the sandbox lab sets both
	var ui = runner.make_studio_ui("sandbox_first")
	ui.show_sandbox()
	var sb = ui.sandbox_ui
	sb.load_encounter("base:enc_hours")
	sb.set_first(1)
	sb.set_unshuffled(true)
	sb.show()
	var bc = sb.battle_config()
	check(bc["first"] == 1 and bc["player"]["no_shuffle"] and bc["enemy"]["no_shuffle"], "the lab passes who goes first and unshuffled decks")
	check(sb.first_index() == 1 and sb.unshuffled(), "and shows them")
	sb.seed_value = 4
	sb.start()
	check(ui.game.first_attacker == 1, "the battle starts with the enemy attacking first")
	var expect = db.materialize_all(db.deck_list(sb.config["player"]["deck"]))
	if sb.config["player"].get("hand", []).is_empty():
		check(ui.game.players[0]["hand"] == expect.slice(0, 4), "your opening hand is the top of your list")
	sb.set_unshuffled(false)
	sb.set_first(0)
	check(not sb.battle_config()["player"].has("no_shuffle") and not sb.battle_config().has("first"), "defaults leave the config clean")
	completed = true

func test_tournament_round_robin_and_bracket():
	check(Tournament.why_not("round_robin", [{"deck": "a"}, {"deck": "b"}]) != "", "a round robin needs 3 decks")
	check(Tournament.why_not("bracket", [{"deck": "a"}, {"deck": "b"}, {"deck": "c"}]) != "", "a bracket needs 4 or 8")
	var decks = runner._champion_decks(4)
	check(decks.size() == 4, "four starter decks to play with")
	var ents = []
	for d in decks:
		ents.append({"deck": d})
	check(Tournament.why_not("round_robin", [{"deck": decks[0], "you": true}, {"deck": decks[1]}, {"deck": decks[2]}]) != "", "you cannot enter a round robin")
	# round robin: 4 decks, 6 pairings, 2 games each
	var rr = Tournament.new(db)
	check(rr.start("round_robin", ents, {"seed": 3, "games": 2}) == "", "round robin starts")
	check(rr.state["matches"].size() == 6 and not rr.is_over(), "every deck meets every other once")
	rr.run_bots()
	check(rr.is_over() and rr.games_played() == 12, "12 games played")
	var table = rr.standings()
	var total = 0
	for r in table:
		total += r["played"]
		check(r["played"] == 6 and r["won"] + r["lost"] + r["drawn"] == 6, "each deck played 6 games")
	check(total == 24, "every game counts for both decks")
	check(table[0]["points"] >= table[-1]["points"] and rr.winner() == table[0]["entrant"], "the table is sorted and the top wins")
	var again = Tournament.new(db)
	again.start("round_robin", ents, {"seed": 3, "games": 2})
	again.run_bots()
	var same = true
	for k in range(table.size()):
		same = same and again.standings()[k]["points"] == table[k]["points"] and again.standings()[k]["entrant"] == table[k]["entrant"]
	check(same, "the same seed gives the same tournament")
	var saved = Tournament.new(db, JSON.parse_string(JSON.stringify(rr.state)))
	check(saved.is_over() and saved.winner() == rr.winner(), "a saved tournament loads back")
	# bracket with you in it: bots play round 1 around you, then it waits for your match
	var bents = [{"deck": decks[0], "you": true, "name": "You"}]
	for k in range(1, 4):
		bents.append({"deck": decks[k]})
	var br = Tournament.new(db)
	check(br.start("bracket", bents, {"seed": 9, "best_of": 3}) == "", "bracket starts")
	check(br.state["matches"].size() == 2 and br.rounds_total() == 2, "two semi-finals")
	br.run_bots()
	check(br.waiting_for_you() and not br.is_over(), "it stops at your match")
	var i = br.next_match()
	var cfg = br.your_battle(i)
	check(cfg["player"]["deck"] == decks[0] and cfg["source"] == "tournament" and cfg["tournament_match"] == i, "your battle uses your deck")
	var other = br.state["matches"][1 - i] if br.state["matches"].size() == 2 else null
	check(other == null or other["winner"] >= 0, "the other semi-final was played by bots")
	var m = br.state["matches"][i]
	var me = 0
	br.record_game(i, me)
	check(m["winner"] == -1, "best of 3: one win is not enough")
	br.record_game(i, -1)
	br.record_game(i, me)
	check(m["winner"] == me and br.state["matches"].size() == 3 and br.state["round"] == 2, "two wins take you to the final")
	check(br.waiting_for_you(), "and the final is yours to play")
	var fin = br.next_match()
	var foe = br.state["matches"][fin]["a"] if br.state["matches"][fin]["b"] == me else br.state["matches"][fin]["b"]
	br.record_game(fin, foe)
	br.record_game(fin, foe)
	check(br.is_over() and br.winner() == foe, "losing the final crowns the other deck")
	# 8-deck bracket, bots only
	var big = []
	for k in range(8):
		big.append({"deck": decks[k % 4], "name": "Deck %d" % k})
	var b8 = Tournament.new(db)
	b8.start("bracket", big, {"seed": 2})
	b8.run_bots()
	check(b8.is_over() and b8.state["matches"].size() == 7 and b8.winner() >= 0, "8 decks: 7 matches to a champion")
	completed = true

func test_tournament_screen():
	var ui = runner.make_studio_ui("tourney")
	ui.profile.erase("tournament")
	ui.menus.battles_tab = "tournament"
	ui.menus.show_battles()
	var ts = ui.menus.tournament()
	check(ts.t == null and ui.screen == "battles", "the setup shows first")
	ts.format = "bracket"
	ts.size = 4
	ts.yours = runner._champion_decks(1)[0]
	ts.seed_value = 4
	ui.menus.show_battles()
	check(ts.entrants().size() == 4 and ts.entrants()[0]["you"], "you and three bot decks")
	ts.start()
	check(ts.t != null and ts.t.waiting_for_you(), "bots play until your match")
	check(ui.profile["tournament"]["format"] == "bracket", "the tournament is saved in the profile")
	ts.play_yours()
	check(ui.screen == "combat" and ui.battle_config["source"] == "tournament", "your match opens as a battle")
	var before = ts.t.games_played()
	runner._finish_battle(ui, AIPlayer.new("aggressive", "normal"))
	check(ui.game.phase == "over", "the battle finished")
	check(ts.t.games_played() == before + 1, "its result went back to the tournament")
	check(ui._primary()[0] == "BRACKET", "the battle offers the way back")
	check(ui.history.matches[0]["kind"] == "tournament", "and it is in the match history as a tournament game")
	ui.show_tournament()
	check(ui.menus.battles_tab == "tournament" and ui.screen == "battles", "back on the Tournament tab")
	# a fresh screen picks the saved tournament up
	var again = load("res://src/ui/tournament_screen.gd").new(ui)
	check(again.t != null and again.t.games_played() == ts.t.games_played(), "a saved tournament resumes")
	ts.new_tournament()
	check(ts.t != null and ts.confirm_new, "New asks first")
	ts.new_tournament()
	check(ts.t == null and ui.profile["tournament"].is_empty(), "then discards it")
	ts.format = "round_robin"
	ts.size = 3
	ts.games = 1
	ts.start()
	check(ts.t.is_over() and ts.t.games_played() == 3, "a bot round robin plays out")
	ui.menus.show_battles()
	ts.new_tournament()
	ts.new_tournament()
	completed = true

func test_tournament_tiebreak_is_head_to_head():
	var decks = runner._champion_decks(3)
	var t = Tournament.new(db)
	t.start("round_robin", [{"deck": decks[0]}, {"deck": decks[1]}, {"deck": decks[2]}], {"seed": 1, "games": 3})
	# 1 beats 0 two games to one; 0 beats 2 three times; 1 beats 2 twice: 0 and 1 both end on 4 points, 2 losses each
	var plan = {"0-1": [1, 1, 0], "0-2": [0, 0, 0], "1-2": [1, 1, 2]}
	var ms = t.state["matches"]
	for i in range(ms.size()):
		for w in plan["%d-%d" % [ms[i]["a"], ms[i]["b"]]]:
			t.record_game(i, w)
	var table = t.standings()
	check(table[0]["points"] == 4 and table[1]["points"] == 4 and table[0]["lost"] == table[1]["lost"], "level on points and losses")
	check(table[0]["entrant"] == 1 and t.winner() == 1, "the deck that won the meeting between them comes first")
	completed = true

func test_idris_unwrites_the_enemy_deck():
	var gm = make_game()
	var start = gm.players[1]["deck"].size()
	gm.players[0]["hand"] = ["base:idris"]
	gm.priority = 0
	check(gm.apply({"type": "play", "player": 0, "index": 0}), "Idris played")
	check(gm.players[1]["deck"].size() == start - 1 and gm.players[0]["counters"].get("pages_unwritten", 0) == 1, "When summoned: the enemy loses its top card, 1 page")
	gm.players[0]["hand"] = ["base:blot_out"]
	gm.players[0]["mana"] = 10
	gm.priority = 0
	gm.apply({"type": "play", "player": 0, "index": 0})
	check(gm.players[1]["deck"].size() == start - 3 and gm.players[0]["counters"]["pages_unwritten"] == 3, "Blot Out: 2 more")
	var idris = gm.players[0]["board"][0]
	for i in range(4):
		gm.players[0]["hand"] = ["base:blot_out"]
		gm.players[0]["mana"] = 10
		gm.priority = 0
		gm.apply({"type": "play", "player": 0, "index": 0})
	check(idris["card"] == "base:idris_2", "Idris levels up at 10 pages")
	# levelled: an empty enemy deck at Round End wins
	gm.players[1]["deck"] = []
	runner.end_round(gm)
	check(gm.phase == "over" and gm.winner == 0, "Round End with an empty enemy deck wins the game")
	check(gm.log_lines.any(func(l): return str(l).contains("last page")), "for the last page")
	# Lost Chapter draws only when the enemy deck is low
	var g2 = make_game()
	g2.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit"]
	g2.players[0]["hand"] = ["base:lost_chapter"]
	g2.priority = 0
	g2.apply({"type": "play", "player": 0, "index": 0})
	g2.apply({"type": "pass", "player": 1})
	check(g2.players[0]["hand"].size() == 0, "no draw while the enemy deck is large")
	g2.players[1]["deck"] = g2.players[1]["deck"].slice(0, 12)
	g2.players[0]["hand"] = ["base:lost_chapter"]
	g2.players[0]["mana"] = 10
	g2.priority = 0
	g2.apply({"type": "play", "player": 0, "index": 0})
	g2.apply({"type": "pass", "player": 1})
	check(g2.players[1]["deck"].size() == 10 and g2.players[0]["hand"].size() == 2, "at 10 left: draw 2")
	completed = true

func test_sefa_revives_the_fallen():
	var gm = make_game()
	var sefa = runner.put(gm, 0, "base:sefa")
	var acolyte = runner.put(gm, 0, "base:kindling_acolyte")
	gm.players[0]["nexus"] = 10
	gm.players[0]["hand"] = ["base:pyre_offering"]
	gm.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	gm.priority = 0
	gm.apply({"type": "play", "player": 0, "index": 0, "target": acolyte["uid"]})
	gm.apply({"type": "pass", "player": 1})
	check(gm.find_unit(acolyte["uid"]) == null and gm.players[0]["nexus"] == 12, "Pyre Offering kills the ally; its Last Breath heals 2")
	check(gm.players[0]["hand"].size() == 2, "and draws 2")
	runner.end_round(gm)
	var back = gm.players[0]["board"].filter(func(u): return u["card"] == "base:kindling_acolyte")
	check(back.size() == 1 and gm.players[0]["counters"].get("rekindled", 0) == 1, "Round End: the acolyte comes back, 1 Rekindled")
	var count = gm.players[0]["board"].size()
	runner.end_round(gm)
	check(gm.players[0]["board"].size() == count and gm.players[0]["counters"]["rekindled"] == 1, "nothing to revive: nothing happens")
	gm.players[0]["counters"]["rekindled"] = 2
	gm.players[0]["dead"].append("base:recruit")
	runner.end_round(gm)
	check(sefa["card"] == "base:sefa_2", "Sefa levels up at 2 Rekindled")
	# Ember Pilgrim is bigger once an ally has died
	var g2 = make_game()
	g2.players[0]["hand"] = ["base:ember_pilgrim"]
	g2.priority = 0
	g2.apply({"type": "play", "player": 0, "index": 0})
	check(g2.players[0]["board"][0]["power"] == 3, "no deaths yet: a plain 3|3")
	g2.players[0]["counters"]["allies_died"] = 1
	g2.players[0]["hand"] = ["base:ember_pilgrim"]
	g2.players[0]["mana"] = 10
	g2.priority = 0
	g2.apply({"type": "play", "player": 0, "index": 0})
	check(g2.players[0]["board"][1]["power"] == 5 and g2.players[0]["board"][1]["health"] == 5, "after a death: 5|5")
	completed = true
