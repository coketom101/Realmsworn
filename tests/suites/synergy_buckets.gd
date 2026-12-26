extends "res://tests/suite.gd"
# Synergy buckets (Thomas, 2026-12-06, overhaul Phase 1c): every champion belongs to 1-3 playstyle buckets
# (content/base/synergies.json, champion field "synergies"), and card rewards, shops and support champion offers
# favour what fits the run's champion.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Synergies = preload("res://src/content/synergies.gd")
const ADV = "base:adv_ashen_road"

func _run(champ, seed_value = 5):
	var run = AdventureRun.new(db)
	run.start(ADV, champ, seed_value)
	return run

func test_every_bundled_champion_has_known_buckets():
	var all = runner.bundled_db()
	check(all.synergies.size() >= 12, "the base buckets load (%d)" % all.synergies.size())
	var bad = []
	for cid in all.champions:
		var own = all.champions[cid].get("synergies", [])
		if typeof(own) != TYPE_ARRAY or own.is_empty() or own.size() > Synergies.MAX_BUCKETS \
				or own.any(func(s): return not all.synergies.has(s)):
			bad.append(cid)
	check(bad.is_empty(), "every champion names 1-3 known synergy buckets (missing: %s)" % str(bad))
	check(all.champions.size() >= 140, "all bundled champions checked (%d)" % all.champions.size())
	completed = true

func test_cards_fit_the_buckets_their_rules_describe():
	check(Synergies.of_card(db, "base:recruit").has("base:syn_swarm"), "a 1-cost unit fits Swarm")
	check(not Synergies.of_card(db, "base:recruit").has("base:syn_spells"), "a plain unit is not Spellcraft")
	check(Synergies.of_card(db, "base:warcry").has("base:syn_spells"), "a spell fits Spellcraft")
	check(Synergies.of_card(db, "base:warcry").has("base:syn_empower") and Synergies.of_card(db, "base:warcry").has("base:syn_assault"),
		"War Cry (allies +1|+1, Rally) fits Empower and Assault")
	check(Synergies.of_card(db, "base:rime_totem").has("base:syn_lockdown"), "Rime Totem (Frostbite) fits Frost and stun")
	var armed = db.with_item("base:recruit", db.items.keys()[0])
	check(armed == "" or Synergies.of_card(db, armed) == Synergies.of_card(db, "base:recruit"), "items don't change a card's buckets")
	# every base bucket has enough cards in the offer pool to make a difference
	var pool = db.adventures[ADV]["pools"]["cards"]
	for sid in Synergies.ids(db):
		var n = pool.filter(func(id): return Synergies.of_card(db, id).has(sid)).size()
		check(n >= 12, "%s: %d offer-pool cards fit" % [sid, n])
	completed = true

func test_a_champion_without_buckets_gets_a_guess_from_its_deck():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var c = d.champions["base:champ_orla"]
	c.erase("synergies")
	var guess = Synergies.of_champion(d, "base:champ_orla")
	check(guess.size() == 2 and guess.has("base:syn_equipment"), "Orla's equipment deck guesses Equipment (%s)" % str(guess))
	c["synergies"] = ["base:nope", "base:syn_swarm"]
	check(Synergies.of_champion(d, "base:champ_orla") == ["base:syn_swarm"], "unknown buckets are skipped")
	completed = true

func test_card_offers_favour_the_champions_synergies():
	var run = _run("base:champ_orla")
	check(run.run_synergies() == ["base:syn_equipment", "base:syn_empower"], "the run's buckets come from Orla")
	var fitting = 0
	var home = 0
	for i in range(30):
		var offer = run._roll_choices("card", 3, "")
		check(offer.size() == 3, "offer %d has 3 cards" % i)
		var f = offer.filter(func(id): return run.card_fits_run(id)).size()
		var h = offer.filter(func(id): return run.region_of(id) == run.run_regions()[0]).size()
		check(h >= 2, "offer %d: still 2 cards from Orla's region (%s)" % [i, str(offer)])
		fitting += f
		home += h
	check(fitting >= 45, "most offered cards fit Orla's synergies (%d of 90)" % fitting)
	var gear = 0
	for i in range(30):
		gear += run._roll_choices("card", 3, "").filter(func(id): return Synergies.of_card(db, id).has("base:syn_equipment")).size()
	check(gear >= 25 and gear <= 60, "her main bucket (Equipment) comes first: about one gear card per offer (%d of 90)" % gear)
	# Without the synergy quota the same rolls fit far less often
	var plain = _run("base:champ_orla")
	plain.adventure()["synergy_offers"] = 0
	var plain_fit = 0
	for i in range(30):
		plain_fit += plain._roll_choices("card", 3, "").filter(func(id): return plain.card_fits_run(id)).size()
	plain.adventure().erase("synergy_offers")
	check(plain_fit < fitting, "synergy_offers 0 turns it off (%d < %d)" % [plain_fit, fitting])
	completed = true

func test_shop_cards_favour_the_synergies():
	var run = _run("base:champ_tibbet", 9)
	var fit = 0
	var total = 0
	for i in range(10):
		var shop = run._make_shop({"cards": 3, "powers": 0, "items": 0, "upgrades": 0})["items"]
		for ware in shop:
			if ware["kind"] == "card":
				total += 1
				if run.card_fits_run(ware["id"]):
					fit += 1
	check(total == 30 and fit >= 18, "shop cards mostly fit Tibbet's swarm deck (%d of %d)" % [fit, total])
	completed = true

func test_support_offers_favour_champions_that_share_a_bucket():
	var run = _run("base:champ_tibbet", 3)
	var sharing = 0
	var main_match = 0
	for i in range(20):
		var offer = run._roll_choices("champion", 3, "")
		check(offer.size() == 3 and not offer.has("base:champ_tibbet"), "offer %d: 3 other champions" % i)
		var s = offer.filter(func(id): return not run.support_fit(id).is_empty())
		check(s.size() >= 2, "offer %d: at least 2 share a bucket with Tibbet (%s)" % [i, str(offer)])
		sharing += s.size()
		main_match += offer.filter(func(id): return run.run_synergies().has(Synergies.of_champion(db, id)[0])).size()
	check(main_match >= 36, "most picks have one of Tibbet's buckets as their main one (%d of 60)" % main_match)
	completed = true

func test_reward_screen_marks_fitting_cards_and_supports():
	var ui = make_ui(4)
	ui.profile["settings"]["reward_helper"] = false   # (on, its line takes these marks' place: tests/suites/reward_helper.gd)
	var run = AdventureRun.new(ui.db)
	run.start(ADV, "base:champ_orla", 4)
	ui.run = run
	var fit_card = ""
	var other = ""
	for id in run.adventure()["pools"]["cards"]:
		if fit_card == "" and run.card_fits_run(id):
			fit_card = id
		elif other == "" and not run.card_fits_run(id):
			other = id
	var screens = ui.adventure_ui
	check(screens.synergy_names(fit_card) != "" and screens.synergy_names(other) == "", "synergy_names names only fitting cards")
	var holder = VBoxContainer.new()
	screens._build_reward_row(holder, {"kind": "card", "options": [fit_card, other]}, 1.0, false)
	var badges = holder.find_children("SynergyBadge", "", true, false)
	check(badges.size() == 1, "one SYNERGY badge, on the fitting card")
	holder.free()
	var sharing = ""
	for cid in ui.db.champions:
		if cid != "base:champ_orla" and not run.support_fit(cid).is_empty():
			sharing = cid
			break
	var box = VBoxContainer.new()
	screens._support_offer(box, sharing, 2, func(): pass)
	var lines = box.find_children("SupportSynergy", "", true, false)
	check(lines.size() == 1 and lines[0].text.begins_with("SYNERGY: "), "a support offer lists its buckets")
	box.free()
	ui.free()
	completed = true
