extends "res://tests/suite.gd"
# Guest stars (src/adventure/guest_stars.gd): other champions' star powers found during a run, through power offers
# and the Wandering Star event stop.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const GuestStars = preload("res://src/adventure/guest_stars.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"

func _run(seed_value, champ = CHAMP):
	var run = AdventureRun.new(db)
	run.start(ADV, champ, seed_value)
	return run

func test_portable_stars_work_for_anyone():
	var ids = GuestStars.portable(db)
	check(ids.size() > 100, "many star powers can be guests (%d)" % ids.size())
	var self_words = RegEx.create_from_string("(?i)\\b(I|me|my)\\b|level.?up")
	var clean = true
	for id in ids:
		var p = db.powers[id]
		if p.get("kind", "") != "star_power" or self_words.search(str(p.get("text", ""))) != null or str(id).contains("^"):
			clean = false
		if JSON.stringify(p.get("abilities", [])).contains("champion_on_board"):
			clean = false
	check(clean, "guest stars are star powers with no self words and no champion-on-board conditions")
	check(not ids.has("base:star_veyra_1"), "a star that talks about its owner's level-up is not a guest")
	check(ids == GuestStars.portable(db), "the list is the same every time")
	completed = true

func test_pool_skips_own_stars_and_stops_at_the_cap():
	var run = _run(5)
	var pool = GuestStars.pool(run)
	check(not pool.is_empty(), "a fresh run has guest stars it may be offered")
	check(not pool.any(func(id): return str(db.powers[id].get("champion", "")) == CHAMP), "your own stars are never guests")
	check(pool.all(func(id): return run.why_no_power(id) == ""), "every guest star in the pool can be added")
	run._add_power(pool[0])
	check(GuestStars.held(run) == 1, "the run holds one guest star")
	check(not GuestStars.pool(run).has(pool[0]), "a held guest star is not offered again")
	var second = GuestStars.pool(run)[0]
	run._add_power(second)
	check(GuestStars.held(run) == GuestStars.GUEST_MAX and GuestStars.pool(run).is_empty(), "no more guests at the cap")
	run.state["powers"].clear()
	run.state["guided"] = "guided"
	check(GuestStars.pool(run).is_empty(), "guided runs meet no guest stars")
	completed = true

func test_hooks_need_matching_deck_cards():
	var run = _run(5)
	var hooked = ""
	for id in GuestStars.portable(db):
		var hs = GuestStars.hooks(db, id)
		if not hs.is_empty() and run.deck_tag_count(hs[0]) == 0 and str(db.powers[id].get("champion", "")) != CHAMP:
			hooked = id
			break
	check(hooked != "", "some guest stars lean on a keyword or subtype")
	check(not GuestStars.pool(run).has(hooked), "a star whose keyword the deck lacks is not offered")
	completed = true

func test_offer_slot_is_fixed_and_rare():
	var hits = 0
	var tries = 0
	for s in range(1, 161):
		var run = _run(s)
		run.state["node"] = "n%d" % s
		var a = GuestStars.offer_slot(run)
		check(a == GuestStars.offer_slot(run), "the same run and stop give the same guest slot")
		tries += 1
		if a != "":
			hits += 1
			check(GuestStars.fits(run, a), "an offered guest fits the run")
	var rate = 100.0 * hits / tries
	check(rate > 5.0 and rate < 30.0, "about %d%% of power offers hold a guest star (%.1f%%)" % [GuestStars.GUEST_OFFER_CHANCE, rate])
	completed = true

func test_wandering_star_stop():
	var placed = 0
	var found = null
	for s in range(1, 41):
		var run = _run(s)
		for n in run.adventure()["nodes"]:
			if n.get("guest_star", false):
				placed += 1
				if found == null:
					found = [run, n["id"]]
	check(placed > 5 and placed < 35, "about half the runs meet the Wandering Star (%d of 40)" % placed)
	check(found != null, "a run with the stop was found")
	if found == null:
		completed = true
		return
	var run = found[0]
	var id = found[1]
	check(db.adventures[ADV]["nodes"].all(func(n): return not n.get("guest_star", false)), "the content map is never changed")
	run.state["gold"] = 200
	run.state["status"] = "map"
	run.state["node"] = id
	run.state["status"] = "event"
	check(run.event_options()[0]["reward"]["pool"] == GuestStars.POOL, "its first option offers guest stars")
	check(run.why_cannot_pick(0) == "", "it can be paid for with gold")
	check(run.pick_event(0), "picking it works")
	check(run.state["gold"] == 110, "it costs 90 gold")
	check(run.state["status"] == "reward" and run.state["offer"]["options"].size() == 3, "three guest stars are offered")
	var pick = run.state["offer"]["options"][0]
	check(GuestStars.is_guest(run, pick), "the offer holds guest stars")
	run.choose_reward(0)
	check(run.state["powers"].has(pick), "the chosen guest star joins the run")
	check(run.encounter_config()["player"]["powers"].has(pick) if run.state["status"] == "combat" else true, "it goes into battles")
	completed = true

func test_wandering_star_refuses_when_nothing_fits():
	var run = _run(3)
	run.state["gold"] = 200
	var opt = db.stops[GuestStars.STOP_EVENT]["event"]["options"][0]
	check(run.wayfarers().why_not_option(opt) == "", "with room for a guest the option is open")
	var pool = GuestStars.pool(run)
	run._add_power(pool[0])
	run._add_power(pool[1])
	check(run.wayfarers().why_not_option(opt) != "", "at the cap the option says why it is closed")
	completed = true

func test_a_guest_star_fires_in_battle():
	var gem_star = ""
	for id in GuestStars.portable(db):
		for a in db.powers[id].get("abilities", []):
			if a.get("trigger", "") == "game_start" and a.get("effects", []).any(func(e): return e.get("op", "") == "gain_gem" and int(e.get("amount", 0)) == 1):
				gem_star = id
		if gem_star != "":
			break
	check(gem_star != "", "a guest star that gains a mana gem at Game Start exists")
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var plain = Combat.new(db, 7)
	plain.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	var with = Combat.new(db, 7)
	with.setup({"player": {"cards": filler, "powers": [gem_star]}, "enemy": {"cards": filler}})
	for g in [plain, with]:
		g.apply({"type": "mulligan", "player": 0, "indices": []})
		g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(int(with.players[0]["gems"]) == int(plain.players[0]["gems"]) + 1, "another champion's star gives this champion its gem")
	completed = true
