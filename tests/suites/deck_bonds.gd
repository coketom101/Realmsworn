extends "res://tests/suite.gd"
# Deck Bonds (src/content/deck_bonds.gd, content/base/deck_bonds.json from tools/deck_bonds.py): run-wide bonuses for a
# deck built around one keyword or one subtype, tiers at 4 / 8 / 12 cards (Kinship 12 / 18 / 24), frozen per battle by main.start_run_battle.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")

const ADV = "base:adv_frostmere"

# Content unit ids with a keyword (and no other bond keyword where possible), cheapest first.
func _units_with(kw, n := 1) -> Array:
	var out = []
	var ids = db.content_card_ids()
	ids.sort()
	for id in ids:
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("token", false) and c.get("keywords", []).has(kw) and not db.champions.values().any(func(ch): return ch.get("card", "") == id):
			out.append(id)
			if out.size() >= n:
				break
	return out

func _units_of(sub, n := 1) -> Array:
	var out = []
	var ids = db.content_card_ids()
	ids.sort()
	for id in ids:
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("token", false) and c.get("subtypes", []) == [sub] and c.get("keywords", []).is_empty():
			out.append(id)
			if out.size() >= n:
				break
	return out

func _plain_spell() -> String:
	var ids = db.content_card_ids()
	ids.sort()
	for id in ids:
		var c = db.cards[id]
		if c.get("type", "") == "spell" and c.get("keywords", []).is_empty():
			return id
	return ""

func _run(deck: Array, bonds := true):
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_kael", 5)
	for n in db.adventures[ADV]["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["deck"] = deck
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 3, "history": [], "bonds": bonds}
	return run

# Both sides keep their opening hands, so Game Start powers fire.
func _keep_hands(game):
	for p in [0, 1]:
		game.apply({"type": "mulligan", "player": p, "indices": []})

func test_every_bond_tier_builds_a_power():
	check(db.deck_bonds.size() >= 11, "%d bonds" % db.deck_bonds.size())
	var kin = 0
	for bid in db.deck_bonds:
		var b = db.deck_bonds[bid]
		var want = [12, 18, 24] if DeckBonds.is_kin(b) else [4, 8, 12]
		check(b["tiers"].size() == 3 and b["tiers"].map(func(t): return int(t["count"])) == want, "%s tiers at %s" % [bid, str(want)])
		if DeckBonds.is_kin(b):
			kin += 1
			for sid in db.subtypes:
				for i in range(1, 4):
					var pid = DeckBonds.power_id(bid, i, sid)
					var p = db.ability_source(pid)
					check(p != null and not str(p["text"]).contains("{") and not JSON.stringify(p["abilities"]).contains("{subtype}"),
						"%s fills its placeholders" % pid)
		else:
			check(db.keywords.has(b["keyword"]), bid + " names a known keyword")
			for i in range(1, 4):
				var p = db.ability_source(DeckBonds.power_id(bid, i))
				check(p != null and p.get("bond", false) and int(p.get("weight", 1)) == 0, "%s tier %d is a bond power" % [bid, i])
				check(p != null and p["rarity"] == ["common", "rare", "epic"][i - 1], "rarity rises with the tier")
	check(kin == 1, "one Kinship bond")
	check(db.ability_source("base:bond_elusive=9") == null and db.ability_source("base:bond_kin=1") == null \
		and db.ability_source("base:bond_kin=1=nosuchkind") == null and db.ability_source("base:nothing=1") == null, "bad ids build nothing")
	check(db.ability_source("base:bond_kin=2=beast")["name"] == "Beast Kinship II", "a Kinship tier is named after its kind")
	completed = true

func test_counts_copies_and_items_and_turns_tiers_on():
	var el = _units_with("elusive", 2)
	var filler = _plain_spell()
	check(el.size() == 2 and filler != "", "test cards found")
	var deck = [el[0], el[0], el[1], filler, filler]
	var prog = DeckBonds.progress(db, deck)
	var e = prog.filter(func(x): return x["id"] == "base:bond_elusive")
	check(e.size() == 1 and e[0]["have"] == 3 and e[0]["tier"] == 0 and e[0]["next"] == 4, "three Elusive cards: 3/4, nothing on")
	deck.append(el[1])
	check(DeckBonds.bonus_powers(db, deck).has("base:bond_elusive=1"), "the fourth turns tier I on")
	check(not DeckBonds.bonus_powers(db, deck).has("base:bond_elusive=2"), "not tier II yet")
	for i in range(8):
		deck.append(el[0])
	var on = DeckBonds.bonus_powers(db, deck)
	check(on.has("base:bond_elusive=1") and on.has("base:bond_elusive=2") and on.has("base:bond_elusive=3"), "twelve cards: every tier on (%s)" % str(on))
	# A keyword an item gives counts too.
	var item = ""
	for iid in db.items:
		var it = db.items[iid]
		if it.get("keywords", []).has("tough") and it.get("applies_to", []).has("unit") and it.get("subtypes", []).is_empty() and not it.has("min_cost") and not it.has("max_cost") and not str(iid).contains("^"):
			item = iid
			break
	var plain = _units_of("beast", 1)
	check(item != "" and plain.size() == 1, "a Tough item and a plain unit")
	var worn = db.with_item(plain[0], item)
	check(DeckBonds.tags_of(db, worn)["keywords"].has("tough"), "the item's keyword counts: " + str(worn))
	completed = true

func test_feeds_names_the_tier_an_offer_turns_on():
	var el = _units_with("elusive", 1)
	var deck = [el[0], el[0], el[0]]
	var f = DeckBonds.feeds(db, deck, el[0], 2)
	var e = f.filter(func(x): return x["id"] == "base:bond_elusive")
	check(e.size() == 1 and e[0]["have"] == 3 and e[0]["after"] == 5 and e[0]["tier_text"] == "Elusive Bond I", "two copies take 3 -> 5 and turn on I: %s" % str(f))
	var more = DeckBonds.feeds(db, deck + [el[0]], el[0], 1)
	check(more.filter(func(x): return x["id"] == "base:bond_elusive")[0]["tier_text"] == "", "a card that adds without a new tier names none")
	completed = true

func test_battles_get_bond_powers_only_when_frozen_on():
	var el = _units_with("elusive", 1)
	var deck = []
	for i in range(8):
		deck.append(el[0])
	var cfg = _run(deck).encounter_config()
	check(cfg["player"]["powers"].has("base:bond_elusive=1") and cfg["player"]["powers"].has("base:bond_elusive=2"), "frozen on: tiers I and II join your powers")
	check(not cfg["player"]["powers"].has("base:bond_elusive=3"), "eight cards: not III")
	check(cfg["enemy"]["powers"].all(func(p): return not str(p).contains(DeckBonds.SEP)), "the enemy gets none")
	var off = _run(deck, false).encounter_config()
	check(off["player"]["powers"].all(func(p): return not str(p).contains(DeckBonds.SEP)), "frozen off (old battles, sims): none")
	var none = _run(deck)
	none.state["combat"].erase("bonds")
	check(none.encounter_config()["player"]["powers"].all(func(p): return not str(p).contains(DeckBonds.SEP)), "not frozen at all: none")
	# The battle starts and the Game Start Everywhere buff reaches an Elusive unit summoned later.
	var game = Combat.new(db, 3)
	game.setup(cfg)
	_keep_hands(game)
	var base_power = int(db.cards[el[0]].get("power", 0))
	var shown = game.shown_stats(0, el[0])
	check(int(game.everywhere_bonus(0, el[0]).get("power", 0)) >= 1,
		"Elusive Bond I: your Elusive cards carry Everywhere +1|+0 (%s, printed %d)" % [str(shown), base_power])
	completed = true

func test_kinship_bonds_each_subtype():
	var beasts = _units_of("beast", 2)
	check(beasts.size() == 2, "two plain Beasts")
	var deck = []
	for i in range(18):
		deck.append(beasts[i % 2])
	var on = DeckBonds.bonus_powers(db, deck)
	check(on.has("base:bond_kin=1=beast") and on.has("base:bond_kin=2=beast") and not on.has("base:bond_kin=3=beast"), "eighteen Beasts: Beast Kinship I and II (%s)" % str(on))
	var cfg = _run(deck).encounter_config()
	var game = Combat.new(db, 3)
	game.setup(cfg)
	_keep_hands(game)
	check(game.players[0]["powers"].has("base:bond_kin=2=beast") if game.players[0].has("powers") else cfg["player"]["powers"].has("base:bond_kin=2=beast"), "the battle holds the Kinship tiers")
	# Summon a Beast: tier I (Everywhere +1|+0) and tier II (+1|+1 on summon) both reach it, next to the same battle
	# without bonds (the run's own powers may buff it too).
	var plain = Combat.new(db, 3)
	plain.setup(_run(deck, false).encounter_config())
	_keep_hands(plain)
	var u = game.summon(0, beasts[0])
	game._resolve_events()
	var v = plain.summon(0, beasts[0])
	plain._resolve_events()
	check(int(u["power"]) == int(v["power"]) + 2 and int(u["health"]) == int(v["health"]) + 1,
		"a summoned Beast gets +2|+1 (%d|%d against %d|%d)" % [int(u["power"]), int(u["health"]), int(v["power"]), int(v["health"])])
	completed = true

func test_run_panel_lists_bonds_and_offers_say_what_they_feed():
	var ui = make_ui(3)
	var el = _units_with("elusive", 1)
	var run = _run([el[0], el[0], el[0], el[0], el[0], el[0]])
	run.state["status"] = "map"
	run.state["combat"] = {}
	ui.run = run
	var side = VBoxContainer.new()
	ui.adventure_ui._build_sidebar(side)
	var row = side.find_child("Bond_base_bond_elusive", true, false)
	check(row != null, "the run panel lists the Elusive Bond")
	var texts = []
	if row != null:
		for c in row.get_children():
			if c is Label:
				texts.append(c.text)
	check(" ".join(PackedStringArray(texts)).contains("6/8"), "with its count toward the next tier: %s" % str(texts))
	check(ui.adventure_ui.bond_note(el[0], 2).contains("Elusive Bond 6 -> 8 (turns on Elusive Bond II)"), "an offer says what it feeds: " + ui.adventure_ui.bond_note(el[0], 2))
	check(ui.adventure_ui.bond_tier_up(el[0], 2) and not ui.adventure_ui.bond_tier_up(el[0], 1), "BOND UP only when a tier turns on")
	side.free()
	ui.run = null
	completed = true

func test_start_run_battle_freezes_the_setting():
	var ui = make_ui(3)
	var el = _units_with("elusive", 1)
	var deck = []
	for i in range(4):
		deck.append(el[0])
	var run = _run(deck)
	run.state["combat"] = {"seed": 3, "history": []}
	ui.run = run
	ui.bonds_live = true
	ui.start_run_battle()
	check(run.state["combat"].get("bonds", false) == true, "a new battle freezes Deck Bonds on")
	check(ui.game.players[0]["powers"].has("base:bond_elusive=1") if ui.game.players[0].has("powers") else true, "and its powers are in play")
	run.state["combat"] = {"seed": 3, "history": [{"type": "pass", "player": 0}]}
	ui.start_run_battle()
	check(run.state["combat"].get("bonds", true) == false, "a battle saved part-way before them stays without")
	ui.profile["settings"]["deck_bonds"] = false
	run.state["combat"] = {"seed": 3, "history": []}
	ui.start_run_battle()
	check(run.state["combat"].get("bonds", true) == false, "the setting off: none")
	ui.profile["settings"].erase("deck_bonds")
	ui.bonds_live = null
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	completed = true
