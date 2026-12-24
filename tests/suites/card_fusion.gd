extends "res://tests/suite.gd"
# Card fusion at the camp (Thomas, 2026-12-22): two cards of a run's deck become one stronger card with both effects.
# src/engine/fusion.gd (the fused card), src/adventure/camp_fusion.gd (the camp's rules), src/ui/fuse_screen.gd (the page).
const Fusion = preload("res://src/engine/fusion.gd")
const CampFusion = preload("res://src/adventure/camp_fusion.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const BattleFreeze = preload("res://src/save/battle_freeze.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"

func _fuse(a, b) -> String:
	var id = Fusion.fuse(db, a, b)
	check(id != "", "%s and %s fuse (%s)" % [a, b, Fusion.why_not(db, a, b)])
	return id

func _saved(state):
	return SaveSystem.new()._ints(JSON.parse_string(JSON.stringify(state)))

# A run at a camp with this deck (at least MIN_DECK cards are added as Quarry Brutes).
func _camp(deck):
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 9)
	for n in run.adventure()["nodes"]:
		if n["type"] == "healer":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "healer"
	run.state["deck"] = deck.duplicate()
	for i in range(AdventureRun.MIN_DECK):
		run.state["deck"].append("base:brute")
	return run

# ---------- the fused card ----------
func test_two_units_become_one():
	var id = _fuse("base:recruit", "base:brute")
	var a = db.cards["base:recruit"]
	var b = db.cards["base:brute"]
	var c = db.cards[id]
	check(c["power"] == a["power"] + b["power"] and c["health"] == a["health"] + b["health"], "stats add up")
	check(c["cost"] == max(a["cost"], b["cost"]), "at the dearer card's cost")
	check(b.get("keywords", []).all(func(k): return c["keywords"].has(k)), "with the other card's keywords")
	check(db.base_of(id) == "base:recruit" and c["name"] != a["name"], "it counts as the first card under a new name (%s)" % c["name"])
	check(db.art_file(id) == db.art_file("base:recruit") and db.fused_art(id) == db.art_file("base:brute"), "it shows both pictures")
	check(Fusion.why_not(db, id, "base:bolt") != "" and Fusion.fuse(db, "base:bolt", id) == "", "a fused card is not fused again")
	check(Fusion.why_not(db, "base:recruit", "base:pyre") != "", "a unit and a landmark do not fuse")
	completed = true

func test_a_spell_inside_a_unit_goes_off_when_summoned():
	var id = _fuse("base:bolt", "base:recruit")
	var c = db.cards[id]
	check(c["type"] == "unit" and db.base_of(id) == "base:recruit", "the unit leads whichever was tapped first")
	check(str(c["text"]).contains("When summoned") and str(c["text"]).contains("strongest enemy"), "the card says what the spell does (%s)" % c["text"])
	var g = make_game()
	var weak = runner.put(g, 1, "base:recruit")
	var strong = runner.put(g, 1, "base:brute")
	var before = [g.health_of(weak), g.health_of(strong)]
	runner.give(g, id)
	check(runner.play_on(g), "it is played like any unit")
	check(g.health_of(weak) == before[0] and (not g.players[1]["board"].has(strong) or g.health_of(strong) == before[1] - 3), "the bolt hits the strongest enemy")
	check(g.error == "", "no engine error")
	completed = true

func test_two_spells_share_one_target():
	var id = _fuse("base:bolt", "base:spark")
	var c = db.cards[id]
	check(c["speed"] == "fast" and c["effects"].size() == 2 and c.get("target", "") == "any_unit", "one fast spell with one target")
	var g = make_game()
	var foe = runner.put(g, 1, "base:brute")
	foe["health"] = 20
	var before = g.health_of(foe)
	runner.give(g, id)
	check(runner.play_on(g, foe["uid"]), "it is cast at a unit")
	while not g.stack.is_empty() and g.error == "":
		g.apply({"type": "pass", "player": g.priority})
	check(g.health_of(foe) == before - 4, "both spells hit it (%d)" % (before - g.health_of(foe)))
	completed = true

func test_equipment_and_landmarks():
	var worn = db.cards[_fuse("base:iron_edge", "base:recruit")]
	check(worn["type"] == "unit" and worn["power"] == 4, "equipment inside a unit gives its stats")
	var edge = _fuse("base:iron_edge", "base:bolt")
	check(db.cards[edge]["type"] == "equipment", "a spell inside equipment")
	var g = make_game()
	var me = runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:brute")
	foe["health"] = 20
	var before = g.health_of(foe)
	runner.give(g, edge)
	check(runner.play_on(g, me["uid"]) and g.error == "", "it is equipped")
	check(g.health_of(foe) == before - 3, "and the spell goes off")
	var two = db.cards[_fuse("base:pyre", "base:bolt")]
	check(two["type"] == "landmark" and two["countdown"] == 2 and two["abilities"].size() == 2, "a landmark keeps its countdown and casts the spell")
	completed = true

func test_a_champion_keeps_the_fusion_when_it_levels():
	var id = _fuse("base:brute", "base:veyra")
	var c = db.cards[id]
	check(db.base_of(id) == "base:veyra" and c["champion"] and c["name"] == db.cards["base:veyra"]["name"], "the champion leads and keeps the name")
	check(Fusion.why_not(db, "base:veyra", "base:veyra") != "", "two champions do not fuse")
	var g = make_game()
	var u = runner.put(g, 0, id)
	g.transform(u, "base:veyra_2")
	check(Fusion.inner(u["card"]) == "base:brute", "levelled up, it is still fused (%s)" % u["card"])
	check(g.power_of(u) == db.cards["base:veyra_2"]["power"] + db.cards["base:brute"]["power"], "with both cards' Power")
	completed = true

func test_items_and_missing_cards():
	var item = ""
	for i in db.items:
		if not Fusion.is_item(i) and db.why_no_item("base:brute", i) == "" and not db.free_item(i):
			item = i
			break
	var geared = db.with_item("base:brute", item)
	var id = _fuse("base:recruit", geared)
	check(db.cards[id]["items"].has(item), "the other card brings its items")
	check(db.why_no_item(id, item) == "" or db.why_no_item("base:recruit", item) != "", "the fusion takes no item place")
	var run = AdventureRun.new(db)
	check(not run.item_offered(Fusion.item_of("base:brute")), "a fusion is never offered as an item")
	# an update or a pack took the other card away: the first card is still there
	var lost = "base:recruit@fused:gone:card"
	check(db.materialize(lost) and db.cards[lost]["power"] == db.cards["base:recruit"]["power"], "a missing half leaves the card as it was")
	completed = true

# ---------- the camp ----------
func test_the_camp_pairs_copies():
	var run = _camp(["base:recruit", "base:recruit", "base:recruit", "base:bolt", "base:bolt"])
	check(CampFusion.can(run), "the camp offers it")
	var size = run.state["deck"].size()
	var p = CampFusion.plan(run, "base:recruit", "base:bolt")
	check(p.get("made") == 2 and p.get("spent") == 2 and p.get("left") == size - 2, "two pairs (%s)" % str(p))
	var id = CampFusion.fuse(run, "base:recruit", "base:bolt")
	var deck = run.state["deck"]
	check(deck.count(id) == 2 and deck.count("base:recruit") == 1 and not deck.has("base:bolt") and deck.size() == size - 2, "the deck holds them")
	check(run.state["completed"].has(run.state["position"]) and run.state["status"] == "map", "the camp's time is spent")
	check(CampFusion.fuse(run, "base:recruit", "base:brute") == "", "nothing fuses off the camp")
	var told = RunStory.moments(run.state, db).filter(func(m): return m["k"] == "fusion")
	check(told.size() == 1 and told[0]["title"] == db.cards[id]["name"] and told[0]["text"].contains(db.cards["base:bolt"]["name"]), "the run's story tells it (%s)" % str(told))
	check(RunStory.final_deck(run.state, db).any(func(c): return c["id"] == id and c["n"] == 2 and c["new"]), "and shows it as a new card of the final deck")
	# saved and loaded
	var loaded = AdventureRun.new(db, _saved(run.state))
	check(loaded.state["deck"] == deck and db.cards[deck[0]]["type"] == "unit", "a save keeps the fused cards")
	# a new plain copy stays plain
	run._add_card("base:recruit")
	check(run.state["deck"][-1] == "base:recruit", "a copy found later is the plain card (%s)" % run.state["deck"][-1])
	completed = true

func test_the_camp_with_twins_and_champions():
	var run = _camp(["base:recruit", "base:recruit", "base:recruit"])
	var p = CampFusion.plan(run, "base:recruit", "base:recruit")
	check(p.get("made") == 1 and p.get("spent") == 1, "a card with its own copy")
	check(str(db.cards[p["id"]]["name"]).begins_with("Twin "), "is a twin (%s)" % db.cards[p["id"]]["name"])
	check(CampFusion.why_not(_camp(["base:recruit"]), "base:recruit", "base:recruit") != "", "one copy alone has no twin")
	run = _camp(["base:veyra", "base:veyra", "base:bolt"])
	var id = CampFusion.fuse(run, "base:bolt", "base:veyra")
	check(run.state["deck"].count(id) == 2 and not run.state["deck"].has("base:bolt"), "every copy of a champion becomes the fused one")
	run._add_card("base:veyra")
	check(Fusion.is_fused(run.state["deck"][-1]), "and so does a copy that joins later")
	completed = true

func test_the_camp_keeps_a_deck_and_the_guided_run_plain():
	var run = _camp([])
	check(run.state["deck"].size() == AdventureRun.MIN_DECK and CampFusion.why_not(run, "base:brute", "base:brute") != "" and not CampFusion.can(run), "the smallest deck fuses nothing")
	run = _camp(["base:recruit", "base:bolt"])
	run.state["guided"] = true
	check(not CampFusion.can(run), "no fusing in the guided adventure")
	completed = true

# A recruited elite (src/adventure/recruits.gd) keeps its power and answers the call on either side of a fusion.
func test_a_recruit_can_be_fused():
	var elite = db.with_item("base:brute", "base:elite_shield_wall^recruit")
	var item = elite.get_slice("@", 1)
	var run = _camp([elite, "base:recruit"])
	var inside = Fusion.fuse(db, "base:recruit", elite)
	var led = Fusion.fuse(db, elite, "base:recruit")
	for id in [inside, led]:
		check(id != "" and Recruits.is_recruit_card(id), "it is still your recruit")
		var c = db.cards[id]
		check(c["cost"] == max(db.cards[elite]["cost"], db.cards["base:recruit"]["cost"]) \
			and c["power"] == db.cards[elite]["power"] + db.cards["base:recruit"]["power"], "with the elite's size and cost")
		check(c["abilities"].size() == db.cards[elite].get("abilities", []).size() + db.cards["base:recruit"].get("abilities", []).size(), "and its power")
		var g = make_game()
		runner.give(g, id)
		check(runner.play_on(g) and g.error == "", "and can be played")
	check(not Recruits.is_recruit(Fusion.item_of(elite)) and Recruits.is_recruit(item), "the fused half is no recruit's power by itself")
	var ids = BattleFreeze._ids_in(inside)
	check(ids.has("base:brute") and ids.has("base:elite_shield_wall"), "a kept battle keeps the unit and the power (%s)" % str(ids))
	var made = CampFusion.fuse(run, "base:recruit", "base:brute")
	check(Recruits.is_recruit_card(made), "the camp fuses it before plain copies")
	run._add_card("base:recruit")
	check(run.state["deck"][-1] == "base:recruit", "a later plain copy stays plain")
	completed = true

# ---------- battles ----------
func test_a_frozen_battle_keeps_both_halves():
	var id = _fuse("base:recruit", "base:bolt")
	check(not BattleFreeze.plain(id) and not BattleFreeze.plain(Fusion.item_of("base:bolt")), "fused ids are built on demand")
	var ids = BattleFreeze._ids_in(id)
	check(ids.has("base:recruit") and ids.has("base:bolt"), "a battle keeps both cards (%s)" % str(ids))
	completed = true

# A battle saved half way with a fused deck goes on exactly as it was after an update changes one of the halves.
func test_a_saved_battle_survives_an_update():
	var ui = make_ui(61)
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["settings"]["auto_pass"] = false   # the resumed battle waits for you
	ui.start_adventure(ADV, "base:starter_veyra", 61)
	var id = Fusion.fuse(ui.db, "base:brute", "base:bolt")
	ui.run.state["deck"] = []
	for i in range(20):
		ui.run.state["deck"].append(id)
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.enter("a1")
	ui.start_run_battle()
	var g = ui.game
	var bots = [AIPlayer.new("midrange"), AIPlayer.new("midrange")]
	while g.phase != "over" and g.error == "" and (g.history.size() < 14 or g.priority != 0):   # stop on your turn: a resume lets the enemy move
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.apply(bots[p].choose(g, p)):
			break
	ui.run.record_combat(g.history)
	var moves = g.history.size()
	var before = [g.round_num, g.players[0]["hand"].duplicate(), g.players[0]["nexus"], g.players[1]["nexus"], g.players[1]["board"].map(func(u): return u["card"])]
	var saved = _saved(ui.run.state)
	check(saved["combat"]["content"]["cards"].has("base:bolt") and saved["combat"]["content"]["cards"].has("base:brute"), "both halves are kept with the battle")
	var bolt = ui.db.cards["base:bolt"].duplicate(true)
	bolt["cost"] = 9
	bolt["effects"][0]["amount"] = 7
	ui.db.cards["base:bolt"] = bolt
	for d in [ui.db.cards, ui.db.items]:
		for k in d.keys():
			if Fusion.is_item(k) or Fusion.is_fused(k):
				d.erase(k)
	ui.run = AdventureRun.new(ui.db, saved)
	ui.start_run_battle()
	g = ui.game
	check(g.history.size() == moves, "every move is replayed")
	check([g.round_num, g.players[0]["hand"], g.players[0]["nexus"], g.players[1]["nexus"], g.players[1]["board"].map(func(u): return u["card"])] == before, "the battle is as it was")
	check(int(ui.db.cards[id]["cost"]) != int(ui.live_db.cards[id]["cost"]), "it plays on with the cards it started with")
	ui.free()
	completed = true

# Three whole battles between bots with this deck; how many cards they played.
func _bots(d, cards) -> int:
	var played = 0
	for s in range(3):
		var g = Combat.new(d, 40 + s)
		g.setup({"player": {"cards": cards}, "enemy": {"cards": cards}, "rules": Combat.RULES})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 600:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			var act = bots[p].choose(g, p)
			if act.get("type", "") == "play":
				played += 1
			if not g.apply(act):
				check(false, "an illegal move with fused cards: %s" % str(act))
				break
		check(g.phase == "over" and g.error == "", "the battle ends (%s)" % g.error)
	return played

func test_bots_play_fused_cards():
	var mine = []
	for pair in [["base:recruit", "base:bolt"], ["base:brute", "base:recruit"], ["base:bolt", "base:spark"], ["base:iron_edge", "base:spark"], ["base:brute", "base:siphon"]]:
		for i in range(4):
			mine.append(_fuse(pair[0], pair[1]))
	var played = _bots(db, mine)
	check(played > 15, "both sides play their fused cards (%d)" % played)
	completed = true

func test_the_ai_values_the_spell_inside():
	var g = make_game()
	runner.put(g, 1, "base:brute")
	var ai = AIPlayer.new("midrange")
	var with = ai._ability_effects_score(g, 0, db.cards[_fuse("base:recruit", "base:bolt")], ["on_summon"])
	check(with > 0.0, "a bolt that hits an enemy counts for the unit that carries it (%.2f)" % with)
	completed = true

# The small lands' own card fields (dominoes, Bribes, climbing beasts) stay with the card they end up in.
func test_small_land_cards_fuse():
	var d = runner.bundled_db()
	var tiles = Fusion.fuse(d, "expansion1:tile_carrier", "expansion1:standing_tile")
	check(tiles != "" and d.cards[tiles]["tumble"].size() == 2, "both dominoes fall")
	var bribe = Fusion.fuse(d, "expansion1:hired_blades", "expansion1:court_clerk")
	check(bribe != "" and d.cards[bribe]["bribe"] == 5 and not str(d.cards[bribe]["text"]).contains("Bribe 3:"), "one Bribe pays for both (%s)" % d.cards[bribe]["text"])
	var beast = Fusion.fuse(d, "expansion1:ridge_boar", "expansion1:mother_of_herds")
	check(beast != "" and d.cards[beast]["climbs"] == 2, "a fused beast climbs like the quicker one")
	var deck = [tiles, bribe, beast, Fusion.fuse(d, "expansion1:sealed_envelope", "base:recruit"), Fusion.fuse(d, "expansion1:leaning_giant", "base:bolt")]
	check(not deck.has(""), "dominoes and Bribes fuse with other cards")
	check(_bots(d, deck + deck + deck + deck) > 15, "bots play them")
	completed = true

# ---------- the page ----------
func test_the_fuse_page():
	var ui = make_ui(5)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:starter_veyra", 5)
	for n in ui.run.adventure()["nodes"]:
		if n["type"] == "healer":
			ui.run.state["node"] = n["id"]
			break
	ui.run.state["status"] = "healer"
	ui.show_run()
	var go = ui.screen_root.find_child("HealFuse", true, false)
	check(go != null, "the camp offers Fuse")
	go.pressed.emit()
	var page = ui.adventure_ui._stops_part().fuse_page
	check(ui.screen_root.find_child("FuseGo", true, false).disabled, "nothing to fuse yet")
	var a = page.entries[1]["base"]
	page._on_card(a)
	var b = ""
	for e in page.entries:
		if e["base"] != a and page.why_dim(e["base"]) == "":
			b = e["base"]
			break
	page._on_card(b)
	check(ui.screen_root.find_child("FuseResult", true, false) != null and not page.fuse_button.disabled, "two cards show what they become")
	page._on_back()
	check(ui.run.state["status"] == "healer" and ui.screen_root.find_child("HealFuse", true, false) != null, "back at the camp nothing is spent")
	page.show()
	page._on_card(a)
	page._on_card(b)
	page._on_fuse()
	check(ui.run.state["deck"].any(func(id): return Fusion.is_fused(id)) and ui.run.state["status"] != "healer", "FUSE makes the card and breaks camp")
	var info = ui._card_info(ui.run.state["deck"].filter(func(id): return Fusion.is_fused(id))[0])
	check(info.has("fused") and info.has("fused_file"), "cards know their second picture")
	ui.free()
	completed = true

# A fusion that carries a champion's spell isn't that champion's own spell, whenever the card was built: a battle
# and the same battle rebuilt from its save hand out the same stand-in (2026-12-24).
func test_a_fusion_never_becomes_the_champion_spell():
	var own = db.champion_spell_for("base:veyra")
	check(own > "base:bolt", "a card before it in the list (%s)" % own)
	var id = _fuse(own, "base:bolt")
	if not id.begins_with("base:bolt"):
		id = _fuse("base:bolt", own)
	check(str(db.cards[id].get("champion_spell_of", "")) != "" and id < own, "carries the champion's spell and comes first (%s)" % id)
	db._roots = {}   # as after the content is loaded: the list is made again, now with the fused card about
	db._champion_spells = {}
	check(db.champion_spell_for("base:veyra") == own, "the champion's own spell stays the plain card (%s)" % db.champion_spell_for("base:veyra"))
	completed = true
