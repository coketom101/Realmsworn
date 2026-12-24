extends "res://tests/suite.gd"
# A battle keeps the set-up and content it started with (src/save/battle_freeze.gd, 2026-12-18): a battle saved half
# way carries on after an update that changed its cards, powers or enemy instead of starting again from turn 1.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const BattleFreeze = preload("res://src/save/battle_freeze.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:starter_veyra"

# As a save file does it: JSON, then whole numbers back to ints.
func _saved(state):
	return SaveSystem.new()._ints(JSON.parse_string(JSON.stringify(state)))

# A UI in the first battle of an adventure, with `moves` moves played by bots on both sides and saved.
func _battle(seed_value, moves):
	var ui = make_ui(seed_value)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, CHAMP, seed_value)
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.enter("a1")
	ui.start_run_battle()
	var bots = [AIPlayer.new("midrange"), AIPlayer.new("midrange")]
	var g = ui.game
	var steps = 0
	while g.phase != "over" and g.error == "" and g.history.size() < moves and steps < 400:
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.apply(bots[p].choose(g, p)):
			break
	ui.run.record_combat(g.history)
	return ui

# What a resumed battle must match: the board, hands, Nexus and round.
func _picture(g):
	var out = {"round": g.round_num, "phase": g.phase}
	for p in range(2):
		out["hand%d" % p] = g.players[p]["hand"].duplicate()
		out["nexus%d" % p] = g.players[p]["nexus"]
		out["board%d" % p] = g.players[p]["board"].map(func(u): return [u["card"], u.get("power", 0), u.get("health", 0)])
	return out

# An update: every card of the player's deck costs 3 more and hits 2 harder, the enemy's first power is gone.
func _update_content(db, cfg):
	var touched = []
	for id in cfg["player"]["cards"]:
		var base = CardDB.base_of(id)
		if touched.has(base) or not db.cards.has(base):
			continue
		touched.append(base)
		var c = db.cards[base].duplicate(true)
		c["cost"] = int(c["cost"]) + 3
		if c["type"] == "unit":
			c["power"] = int(c.get("power", 0)) + 2
		db.cards[base] = c
	for id in db.cards.keys():   # derived copies (items, hand changes) are rebuilt from the changed cards
		if not BattleFreeze.plain(id):
			db.cards.erase(id)
	return touched

func test_a_new_battle_keeps_its_content():
	var ui = _battle(71, 0)
	var cmb = ui.run.state["combat"]
	check(typeof(cmb.get("config")) == TYPE_DICTIONARY, "a new battle keeps its set-up")
	check(typeof(cmb.get("content")) == TYPE_DICTIONARY, "and its content")
	var content = cmb.get("content", {})
	var champ = CardDB.base_of(ui.run.state["champion"])
	check(content.get("cards", {}).has(champ), "the champion's card is kept")
	var forms = CardDB.level_forms(ui.db.cards[champ])
	check(not forms.is_empty() and forms.all(func(f): return content["cards"].has(CardDB.base_of(f))), "with every level-up form")
	for id in cmb["config"]["player"]["cards"] + cmb["config"]["enemy"].get("cards", []):
		if not content["cards"].has(CardDB.base_of(id)):
			check(false, "deck card %s is kept" % id)
	check(cmb["config"]["enemy"].get("powers", []).all(func(pw): return content.get("powers", {}).has(pw) or content.get("relics", {}).has(pw) or not BattleFreeze.plain(pw)), "the enemy's powers are kept")
	check(content["cards"].keys().all(func(id): return BattleFreeze.plain(id)), "derived cards are not kept (they rebuild)")
	check(is_same(ui.run.encounter_config(), ui.run.encounter_config()) == false and ui.run.encounter_config() == cmb["config"], "the run gives the kept set-up back")
	var size = JSON.stringify(ui.run.state).length()
	print("  saved run with a kept battle: %d kB (content %d kB)" % [size / 1024, JSON.stringify(content).length() / 1024])
	check(size < 600 * 1024, "the save stays small")
	ui.free()
	completed = true

func test_unchanged_content_uses_the_game_database():
	var ui = _battle(72, 30)
	var before = _picture(ui.game)
	var saved = _saved(ui.run.state)
	ui.run = AdventureRun.new(ui.db, saved)
	ui.start_run_battle()
	check(ui.live_db == null, "nothing changed: no copy of the database")
	check(ui.game.history.size() == saved["combat"]["history"].size(), "the battle carries on")
	check(_picture(ui.game) == before, "where it was left")
	ui.free()
	completed = true

func test_a_half_played_battle_survives_an_update():
	var ui = _battle(73, 40)
	var moves = ui.game.history.size()
	check(moves >= 20, "the battle is under way (%d moves)" % moves)
	var before = _picture(ui.game)
	var saved = _saved(ui.run.state)
	var live = ui.db
	var touched = _update_content(live, saved["combat"]["config"])
	var foe_powers = saved["combat"]["config"]["enemy"].get("powers", [])
	for pw in foe_powers:
		if live.powers.has(pw):
			live.powers.erase(pw)   # removed from the game
	check(not touched.is_empty(), "the update changed the battle's cards")
	# Without the kept content the moves no longer fit (this is what restarted battles before).
	var old_style = saved.duplicate(true)
	old_style["combat"].erase("config")
	old_style["combat"].erase("content")
	var g_old = Combat.new(live, old_style["combat"]["seed"])
	g_old.setup(AdventureRun.new(live, old_style).encounter_config())
	var all_fit = true
	for a in old_style["combat"]["history"]:
		if not g_old.apply(a):
			all_fit = false
			break
	check(not all_fit or _picture(g_old) != before, "today's content would replay a different battle")
	# With it, the battle carries on where it was.
	ui.run = AdventureRun.new(live, saved)
	ui.start_run_battle()
	check(ui.live_db == live and ui.db != live, "the battle plays on its own copy of the database")
	check(ui.game.history.size() == moves, "no restart: all %d moves are kept" % moves)
	check(_picture(ui.game) == before, "the board, hands and Nexus are as they were")
	var champ = touched[0]
	check(int(ui.db.cards[champ]["cost"]) == int(saved["combat"]["content"]["cards"][champ]["cost"]), "the battle shows its own cards")
	check(int(live.cards[champ]["cost"]) == int(ui.db.cards[champ]["cost"]) + 3, "the game's database keeps the update")
	# Derived cards made during the battle come from the kept cards.
	var mod = ui.db.with_mods(champ, -1)
	check(mod != "" and int(ui.db.cards[mod]["cost"]) == max(0, int(ui.db.cards[champ]["cost"]) - 1), "hand changes build on the kept card")
	check(not live.cards.has(mod) or int(live.cards[mod]["cost"]) != int(ui.db.cards[mod]["cost"]), "and never leak into the game's database")
	# Undo (Take back) rebuilds from the same set-up and content.
	ui._rebuild(ui.game.history.slice(0, moves - 1))
	check(ui.game.history.size() == moves - 1, "undo replays on the kept content")
	# Leaving the battle goes back to the game's database.
	ui.show_menu()
	check(ui.live_db == null and is_same(ui.db, live), "off the battle screen the game's database is back")
	ui.free()
	completed = true

func test_an_old_save_keeps_its_content_from_now_on():
	var ui = _battle(74, 25)
	var before = _picture(ui.game)
	var saved = _saved(ui.run.state)
	saved["combat"].erase("config")   # saved by a version before kept content
	saved["combat"].erase("content")
	ui.run = AdventureRun.new(ui.db, saved)
	ui.start_run_battle()
	check(ui.game.history.size() == saved["combat"]["history"].size() and _picture(ui.game) == before, "it replays as before")
	check(ui.run.state["combat"].has("config") and ui.run.state["combat"].has("content"), "and keeps its content for the next update")
	ui.free()
	completed = true

func test_a_battle_that_cannot_replay_restarts_on_todays_content():
	var ui = _battle(75, 25)
	var saved = _saved(ui.run.state)
	saved["combat"]["history"].append({"type": "no_such_move"})
	ui.run = AdventureRun.new(ui.db, saved)
	ui.start_run_battle()
	check(ui.game.history.is_empty() or ui.game.phase == "mulligan", "a move that no longer fits restarts the battle")
	check(ui.run.state["combat"].has("content") and ui.live_db == null, "on today's content, kept again")
	ui.free()
	completed = true

func test_battle_db_rebuilds_derived_cards():
	var c = db.cards.keys().filter(func(id): return BattleFreeze.plain(id) and db.cards[id]["type"] == "unit")[0]
	var old = db.cards[c].duplicate(true)
	old["cost"] = int(old["cost"]) + 4
	var copy = BattleFreeze.battle_db(db, {"cards": {c: old}})
	check(int(copy.cards[c]["cost"]) == int(old["cost"]), "kept entries are laid over")
	check(int(db.cards[c]["cost"]) == int(old["cost"]) - 4, "the database itself is untouched")
	check(copy.cards.keys().all(func(id): return BattleFreeze.plain(id)), "derived entries start empty")
	var mod = copy.with_mods(c, 0, 1, 0)
	check(mod != "" and int(copy.cards[mod]["cost"]) == int(old["cost"]), "and rebuild from the kept entry")
	check(copy.content_key == db.content_key and copy.keywords.size() == db.keywords.size(), "everything else is shared")
	check(BattleFreeze.differences(db, {"cards": {c: BattleFreeze.saved_form(db.cards[c])}}).is_empty(), "an entry read back from a save matches")
	check(BattleFreeze.differences(db, {"cards": {c: old}}) == ["cards:" + c], "a changed one is found")
	completed = true

func test_imported_saves_bring_no_battle_content():
	var SaveTransfer = load("res://src/save/save_transfer.gd")
	var saves = SaveSystem.new("user://test_battle_freeze_import")
	saves.save("default", saves.new_profile("default"))
	var fake = {"cards": {"base:recruit": {"id": "base:recruit", "name": "Changed", "type": "unit", "cost": 0, "power": 99, "health": 99}}}
	saves.save_run("default", {"save_version": 1, "adventure": ADV, "status": "combat", "deck": [], "powers": [], "relics": [],
		"combat": {"seed": 3, "history": [], "config": {"player": {"cards": ["base:recruit"]}}, "content": fake}})
	var r = SaveTransfer.read(SaveTransfer.to_text(SaveTransfer.bundle(saves, "default", "2.6.7", [], 1765000000)))
	check(r["ok"], "the save reads")
	var cmb = r["bundle"]["run"]["combat"]
	check(not cmb.has("content"), "a battle's kept cards are not taken from a file")
	check(cmb.has("config") and cmb["history"].is_empty(), "the rest of the battle comes over")
	completed = true

# A save file sorts the keys of a kept deck ({card: copies}), and a deck is shuffled from that order: after an update that
# changed only other content, the enemy's deck must still be dealt as it was (3.0.1 to 3.1).
func test_a_kept_deck_is_shuffled_from_its_own_order():
	var ui = _battle(75, 0)
	ui.db.decks["base:zz_order"] = {"id": "base:zz_order", "name": "Order", "cards": {"base:troll": 5, "base:brute": 5, "base:ranger": 5, "base:duelist": 5}}
	var enemy = ui.run.state["combat"]["config"]["enemy"]
	enemy.erase("cards")
	enemy["deck"] = "base:zz_order"
	var cfg = ui.run.state["combat"]["config"]
	ui.run.state["combat"] = _saved({"seed": 75, "history": [], "config": cfg, "content": BattleFreeze.capture(ui.db, cfg)["content"]})
	var deal = func(b):
		var g = Combat.new(b["db"], 75)
		g.setup(b["config"])
		return [g.players[1]["hand"], g.players[1]["deck"]]
	var before = deal.call(BattleFreeze.prepare(ui.run, ui.db))
	_update_content(ui.db, {"player": {"cards": cfg["player"]["cards"]}})
	var after = BattleFreeze.prepare(ui.run, ui.db)
	check(after["db"] != ui.db, "the update gives the battle its own database")
	check(not after["changed"].has("decks:base:zz_order"), "the deck itself did not change")
	check(deal.call(after) == before, "and the enemy's cards are dealt in the same order")
	ui.free()
	completed = true
