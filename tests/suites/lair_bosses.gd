extends "res://tests/suite.gd"
# Playing as the bosses (2026-12-25): who can be played, stars and Dread (src/adventure/lairs.gd), a run in the lair
# (lair_run.gd), schemes you announce yourself (src/engine/enemy_plans.gd), the rules no champion has, the pages.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const LairRun = AdventureRun.LairRun
const Lairs = LairRun.Lairs
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const SchemeUI = preload("res://src/ui/scheme_ui.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const FeatureStats = preload("res://src/progression/feature_stats.gd")
const WARDEN = "iron_warden"
const ROAD = "base:adv_ashen_road"

func lair(boss = WARDEN, set = 1, stars = 1, rank = 1, seed_value = 5):
	var run = AdventureRun.new(db)
	LairRun.begin(run, boss, set, stars, rank, seed_value)
	return run

func fight(run):
	LairRun.face(run)
	var gm = Combat.new(run.db, int(run.state["combat"]["seed"]))
	gm.setup(run.encounter_config())
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	return gm

# On to the next round, nobody doing anything, until side 0 may move.
func next_round(gm):
	var n = gm.round_num
	for guard in range(60):
		if gm.winner != -1 or (gm.round_num != n and gm.priority == 0 and gm.choices.is_empty()):
			return
		if not gm.choices.is_empty():   # a card or a star asks something: the first answer will do
			gm.apply(gm.legal_actions(int(gm.choices[0]["player"])).filter(func(a): return a["type"] == "choose")[0])
			continue
		gm.apply({"type": "pass", "player": gm.priority} if gm.attacks.is_empty() else {"type": "block", "player": gm.priority, "blocks": {}})

# Wins the fight in front of the run, with `left` of your Nexus.
func beat(run, left = 40, how = "big"):
	LairRun.face(run)
	run.state["combat"]["how"] = how
	LairRun.finish(run, 0, left)

# A small battle in which side 0 plays its own schemes.
func schemer(extra = {}):
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var run = lair()
	var plans = LairRun.schemes(run, filler, [])
	plans.merge(extra, true)
	var gm = Combat.new(db, 7)
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler, "plans": plans, "nexus": 40, "gems": 10}, "enemy": {"cards": filler, "nexus": 40}})
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	for p in range(2):
		for k in range(3):
			gm.summon(p, "base:recruit")
	next_round(gm)
	return gm

func profile_with(road = ""):
	var p = {"champions": {}, "settings": {}}
	if road != "":
		p["champions"]["base:champ_veyra"] = {"adventures": {road: {"won": 1, "lost": 0}}}
	return p

# ---------- who can be played ----------
func test_a_boss_joins_you_when_it_is_beaten():
	var p = profile_with()
	check(Lairs.unlocked_ids(p).is_empty(), "nobody at first")
	check(Lairs.how_to_unlock(db, WARDEN).contains(str(db.adventures[ROAD]["name"])), "the page says where to beat it")
	check(Lairs.unlocked_ids(profile_with(ROAD)) == [WARDEN], "the boss of the road you won, and only that one")
	p["sandbox"] = true
	check(Lairs.unlocked_ids(p).size() == 10, "the testing profile has all ten")
	for b in Lairs.all():
		for road in b["unlock"]:
			check(db.adventures.has(road), "%s: no adventure %s" % [b["id"], road])
	completed = true

func test_dread_lights_stars():
	var p = profile_with(ROAD)
	check(Lairs.record(p, WARDEN)["stars"] == [1, 1, 1], "every set starts with its first star")
	check(not Lairs.light(p, WARDEN, 2), "no Dread, no star")
	p["lairs"] = {WARDEN: {"dread": 5}}
	check(Lairs.light(p, WARDEN, 2) and Lairs.record(p, WARDEN)["stars"] == [1, 2, 1], "a star of that set only")
	check(int(Lairs.record(p, WARDEN)["dread"]) == 5 - Lairs.star_cost(2), "paid")
	p["lairs"][WARDEN] = {"dread": 99, "stars": [6, 1, 1]}
	check(Lairs.next_star(p, WARDEN, 1) == 0 and not Lairs.light(p, WARDEN, 1), "six stars are all of them")
	p["lairs"] = {WARDEN: {"stars": "x", "dread": "y", "rank": 99}}
	check(Lairs.record(p, WARDEN)["stars"] == [1, 1, 1] and Lairs.record(p, WARDEN)["rank"] == 5, "a broken record reads as a new one")
	completed = true

func test_what_a_run_pays():
	var p = profile_with(ROAD)
	var run = lair()
	run.state["lair"]["beaten"] = 3
	run.state["status"] = "lost"
	var got = Lairs.settle(p, run.state)
	check(got["dread"] == 3 and not got["first"] and Lairs.record(p, WARDEN)["best"] == 3, "a Dread for every hero beaten")
	run.state["lair"]["beaten"] = 6
	run.state["status"] = "won"
	got = Lairs.settle(p, run.state)
	check(got["first"] and int(got["currencies"]["gemstones"]) == 100 and got["rank_up"] == 2, "the first win pays and opens the next siege")
	got = Lairs.settle(p, run.state)
	check(not got["first"] and not got["currencies"].has("gemstones") and got["rank_up"] == 0, "once")
	check(Lairs.held(p) == 1 and FeatureStats.value(p, "bosses_held") == 1, "one boss has held its lair")
	completed = true

# ---------- a run ----------
func test_every_boss_and_set_opens_a_battle():
	var none = 0
	for b in Lairs.all():
		for set in range(1, 4):
			var run = lair(b["id"], set, 6)
			var gm = fight(run)
			check(gm.error == "" and gm.winner == -1, "%s set %d: %s" % [b["id"], set, gm.error])
			check(gm.players[0]["nexus"] == run.state["max_nexus"], "%s starts with its own health" % b["id"])
			for p in range(2):
				for k in range(2):
					gm.summon(p, "base:recruit")
			next_round(gm)
			if gm.winner == -1 and EnemyPlans.own_options(gm, 0).is_empty():
				none += 1
			for id in run.state["powers"]:
				check(not db.ability_source(id).is_empty(), "no power " + str(id))
	check(none <= 3, "%d of 30 had no scheme to announce in Round 2" % none)
	completed = true

func test_six_heroes_each_sent_for_a_reason():
	var run = lair()
	var s = run.state["lair"]
	check(s["hero"]["power"] == "" and s["hero"]["stars"] == 0, "the first knows nothing")
	var names = [s["hero"]["champion"]]
	for i in range(5):
		var before = str(s["hero"]["name"])
		beat(run, 40, "swarm")
		check(s["step"] == "spoils" and not LairRun.can_face(run), "first what becomes of them")
		check(LairRun.spoils(run, "corrupt" if i % 2 == 0 else "feast"), "a choice")
		check(s["options"].size() == 3 and s["options"].map(func(id): return Lairs.upgrade(id)["kind"]) == ["trap", "guard", "power"], "one of each kind")
		check(not LairRun.take(run, "nothing") and LairRun.take(run, s["options"][i % 3]), "one of the three")
		check(s["hero"]["power"] == Lairs.data()["answers"]["swarm"]["power"] and str(s["hero"]["why"]).contains(before), "the next one has learned from %s" % before)
		check(not names.has(s["hero"]["champion"]), "somebody new")
		names.append(s["hero"]["champion"])
	check(s["hero"]["stars"] == 6 and s["hero"]["last"] != "", "the last has every star and a second phase")
	var gm = fight(run)
	check(gm.players[1]["powers"].has(s["hero"]["last"]), "and brings it")
	run.state["status"] = "map"
	beat(run)
	check(run.state["status"] == "won" and int(s["beaten"]) == 6, "the lair stands")
	completed = true

func test_health_carries_over_and_a_loss_ends_the_run():
	var run = lair()
	beat(run, 10)
	var rest = int(run.state["lair"]["heroes"][0]["rest"])
	check(rest > 0 and run.state["nexus"] == 10 + rest, "a little comes back")
	var feast = LairRun.feast_heals(run.state)
	LairRun.spoils(run, "feast")
	check(feast > rest and run.state["nexus"] == 10 + rest + feast, "a feast brings more")
	LairRun.take(run, run.state["lair"]["options"][0])
	LairRun.face(run)
	LairRun.finish(run, 1, 0)
	check(run.state["status"] == "lost" and int(run.state["lair"]["beaten"]) == 1, "one lost fight ends it")
	completed = true

func test_a_corrupted_hero_fights_for_you():
	var run = lair()
	var hero = run.state["lair"]["hero"]["card"]
	beat(run)
	LairRun.spoils(run, "corrupt")
	var id = run.state["lair"]["called"][0]
	check(db.base_of(id) != "" and run.state["lair"]["heroes"][0]["taken"], "%s is yours" % id)
	LairRun.take(run, run.state["lair"]["options"][0])
	var cfg = LairRun.config(run) if LairRun.face(run) else {}
	check(cfg["player"]["cards"].count(id) == LairRun.COPIES, "in the deck")
	check(cfg["player"]["called"].has(id), "and called to your hand early")
	check(hero != id, "in its levelled form")
	completed = true

func test_a_run_is_the_same_from_its_seed_and_survives_saving():
	var a = lair("ash_tyrant", 2, 3, 2, 77)
	var b = lair("ash_tyrant", 2, 3, 2, 77)
	check(a.state["lair"]["hero"] == b.state["lair"]["hero"], "the same first hero")
	beat(a)
	LairRun.spoils(a, "corrupt")
	var kept = AdventureRun.new(db)
	kept.state = SaveSystem.new()._ints(JSON.parse_string(JSON.stringify(a.state)))
	LairRun.take(a, a.state["lair"]["options"][1])
	LairRun.take(kept, kept.state["lair"]["options"][1])
	check(a.state["lair"]["hero"]["champion"] == kept.state["lair"]["hero"]["champion"], "the same next hero after saving")
	completed = true

func test_harder_sieges_send_stronger_heroes():
	var one = lair()
	var five = lair(WARDEN, 1, 1, 5)
	check(five.state["lair"]["hero"]["nexus"] > one.state["lair"]["hero"]["nexus"] and five.state["lair"]["hero"]["stars"] > one.state["lair"]["hero"]["stars"], "more health, more stars")
	check(LairRun.strength(five.state["lair"]) > LairRun.strength(one.state["lair"]), "and more strength")
	completed = true

# ---------- schemes ----------
func test_a_scheme_is_announced_bluffed_and_lands():
	var gm = schemer()
	var all = EnemyPlans.own_options(gm, 0)
	check(all.size() >= 2, "a choice of schemes: %s" % str(gm.players[0]["plans"]["list"].map(func(x): return EnemyPlans.why_not(gm, 0, x["id"]))))
	gm.apply({"type": "scheme", "player": 0, "id": all[0]})
	check(gm.error == "" and EnemyPlans.coming(gm, 0)["id"] == all[0], "announced")
	check(SchemeUI.state(gm, 0) == "coming", "the strip says so")
	var mana = gm.players[0]["mana"]
	var other = EnemyPlans.own_options(gm, 0)
	check(not other.has(all[0]) and not other.is_empty(), "a bluff goes to another one")
	gm.apply({"type": "scheme", "player": 0, "id": other[0]})
	check(EnemyPlans.coming(gm, 0)["id"] == other[0] and gm.players[0]["mana"] < mana, "for mana")
	check(EnemyPlans.own_options(gm, 0).is_empty(), "once")
	completed = true

func test_a_scheme_comes_before_the_first_move():
	var gm = schemer()
	gm.apply({"type": "play", "player": 0, "index": 0})
	check(EnemyPlans.own_options(gm, 0).is_empty(), "not after you have acted")
	completed = true

func test_a_stopped_scheme_leaves_you_vulnerable():
	var gm = schemer()
	gm.apply({"type": "scheme", "player": 0, "id": EnemyPlans.own_options(gm, 0)[0]})
	EnemyPlans._stop(gm, 0)
	check(EnemyPlans.vulnerable(gm, 0) and EnemyPlans.raised(gm, 0, 8) == 10, "25% more damage to your Nexus")
	check(not EnemyPlans.vulnerable(gm, 1), "yours only")
	completed = true

func test_the_ai_plays_whole_fights_as_a_boss():
	for boss in ["iron_warden", "star_reader"]:
		var run = lair(boss, 3, 6)
		var gm = fight(run)
		var bots = [AIPlayer.new("midrange", "normal", {}), AIPlayer.new("midrange", "normal", {})]
		var steps = 0
		while gm.winner == -1 and steps < 600:
			gm.apply(bots[gm.priority].choose(gm, gm.priority))
			steps += 1
		check(gm.error == "" and gm.winner != -1, "%s: %s after %d" % [boss, gm.error, steps])
		check(gm.history.any(func(a): return a["type"] == "scheme"), "%s announced something" % boss)
	completed = true

# ---------- the rules no champion has ----------
func test_iron_law_caps_every_hit():
	var run = lair()
	var gm = fight(run)
	var u = gm.summon(0, "base:recruit")
	u["health"] = 9
	gm.damage_unit(u, 7, true)
	check(u["damage"] == 1, "one, whatever hits it: %s" % str(u["damage"]))
	completed = true

func test_the_star_readers_first_cards_are_free():
	var gm = fight(lair("star_reader"))
	check(gm.players[0]["hand"].size() > 0 and gm.play_cost(0, gm.players[0]["hand"][0]) == 0, "the first card costs nothing")
	completed = true

# ---------- the pages ----------
func open_ui():
	var ui = make_ui(3)
	ui.bosses_live = true
	ui.progression.record("base:champ_veyra")["adventures"][ROAD] = {"won": 1, "lost": 0}
	return ui

func find(root, name):
	return root.find_child(name, true, false)

func test_the_section_and_a_boss_page():
	var ui = open_ui()
	ui.lair_ui().show_list()
	check(find(ui.screen_root, "BossGrid").get_child_count() == 10, "all ten, locked ones too")
	ui.lair_ui().show_boss(WARDEN)
	check(find(ui.screen_root, "LairBegin") != null and not find(ui.screen_root, "LairBegin").disabled, "BEGIN")
	var other = open_ui()
	other.lair_ui().show_boss("ash_tyrant")
	var begin = find(other.screen_root, "LairBegin")
	check(begin == null or begin.disabled, "not before you have beaten it")
	completed = true

func test_a_run_through_the_pages():
	var ui = open_ui()
	ui.start_lair(WARDEN, 1, 1, 9)
	find(ui.screen_root, "LairFace").pressed.emit()
	check(ui.run.state["status"] == "combat" and ui.game != null, "the fight begins")
	ui.game.winner = 0
	ui.game.phase = "over"
	ui._on_battle_done()
	check(ui.run.state["lair"]["step"] == "spoils", "won")
	ui.lair_ui()._take_spoils("corrupt")
	ui.lair_ui()._take(ui.run.state["lair"]["options"][0])
	check(int(ui.run.state["lair"]["hero"]["fight"]) == 1, "the second hero")
	ui.resume_adventure()
	check(ui.run.state.has("lair") and int(ui.run.state["lair"]["beaten"]) == 1, "it waits exactly like this")
	ui.run.state["status"] = "lost"
	ui.show_run()
	check(find(ui.screen_root, "LairDone") != null and Lairs.record(ui.profile, WARDEN)["dread"] == 1, "the end pays its Dread")
	ui.show_run()
	check(Lairs.record(ui.profile, WARDEN)["dread"] == 1, "once")
	completed = true

func test_the_home_screen_knows_a_lair_that_waits():
	var ui = open_ui()
	ui.start_lair(WARDEN, 1, 1, 7)
	for id in ui.db.powers.keys().filter(func(x): return str(x).begins_with(Lairs.PREFIX)):   # as after a fresh start
		ui.db.powers.erase(id)
	ui.show_menu()
	var plan = ui.menus.home_play_plan()
	check(plan["go"] == "continue" and plan["line"].contains("Lair") and plan["line"].contains("Hero 1 of 6"), "PLAY goes on with it: " + plan["line"])
	ui.resume_adventure()
	check(LairRun.on(ui.run.state), "and leads back to the lair")
	completed = true
