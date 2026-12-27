extends "res://tests/suite.gd"
# Star sets (Thomas, 2026-12-24): three sets of stars for every champion, one record of what is lit, and a starting deck
# that follows the set. src/progression/star_sets.gd, tools/star_sets.py, src/ui/star_set_picker.gd.
const StarSets = preload("res://src/progression/star_sets.gd")
const Progression = preload("res://src/progression/progression.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const GuestStars = preload("res://src/adventure/guest_stars.gd")
const ChampionGuide = preload("res://src/content/champion_guide.gd")
const Picker = preload("res://src/ui/star_set_picker.gd")
const Effects = preload("res://src/engine/effects.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const CHAMP = "base:champ_veyra"
const OWN = "base:const_veyra"

func _prog(d, profile):
	return Progression.new(d, profile)

func _count(list, id) -> int:
	return list.count(id)

func test_every_champion_has_three_sets_in_order():
	var d = runner.bundled_db()
	var prog = _prog(d, {})
	var bad = []
	var decks = []
	for champ in d.champions:
		var ids = prog.constellations_for(champ)
		if ids.size() < 3 or ids.slice(0, 3).map(func(i): return StarSets.number(d, i)) != [1, 2, 3]:
			bad.append(champ)
			continue
		var own = d.constellations[ids[0]]["nodes"].map(func(n): return n["id"])
		var first = StarSets.deck_list(d, champ, ids[0])
		for id in ids.slice(1, 3):
			if d.constellations[id]["nodes"].map(func(n): return n["id"]) != own or StarSets.home(d, id) != ids[0]:
				bad.append(id)
			var deck = StarSets.deck_list(d, champ, id)
			var card = d.champions[champ]["card"]
			if deck.size() != first.size() or _count(deck, card) != _count(first, card) or deck == first:
				decks.append(id)
			if not deck.all(func(c): return d.cards.has(d.base_of(c))):
				decks.append(id + " (unknown card)")
	check(bad.is_empty(), "sets 1, 2 and 3 with the same stars to light: " + str(bad.slice(0, 8)))
	check(decks.is_empty(), "each spare set changes the deck, not its size or its champion: " + str(decks.slice(0, 8)))
	completed = true

func test_a_star_lit_once_is_lit_in_all_sets():
	var profile = runner.fresh_profile()
	var prog = _prog(db, profile)
	prog.add_currency("fragments:" + CHAMP, 500)
	prog.set_active_constellation(CHAMP, OWN + "_set2")
	check(prog.active_constellation(CHAMP) == OWN + "_set2", "set 2 is played")
	check(prog.unlock_node(OWN + "_set2", "s1"), "its first star is bought")
	var left = prog.currency("fragments:" + CHAMP)
	for id in [OWN, OWN + "_set2", OWN + "_set3"]:
		check(prog.node_unlocked(id, "s1"), "and is lit in " + id)
	check(not prog.unlock_node(OWN + "_set3", "s1") and prog.currency("fragments:" + CHAMP) == left, "nobody pays twice")
	check(not profile["constellations"].has(OWN + "_set2"), "one record holds all three sets")
	var b2 = prog.start_bonuses(CHAMP)
	prog.set_active_constellation(CHAMP, OWN)
	var b1 = prog.start_bonuses(CHAMP)
	check(b2["powers"].has("base:star_veyra_set2_1") and not b2["powers"].has("base:star_veyra_1"), "set 2 brings its own power")
	check(b1["powers"].has("base:star_veyra_1") and not b1["powers"].has("base:star_veyra_set2_1"), "set 1 its own")
	check(b2.has("star_set") and not b1.has("star_set"), "a run is told which set it plays")
	completed = true

func test_a_run_plays_the_set():
	var prog = _prog(db, runner.fresh_profile())
	prog.set_active_constellation(CHAMP, OWN + "_set2")
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", CHAMP, 5, prog.start_bonuses(CHAMP))
	var want = StarSets.deck_list(db, CHAMP, OWN + "_set2")
	var deck = run.state["deck"].map(func(c): return db.base_of(c))
	for id in db.constellations[OWN + "_set2"]["deck"]["in"]:
		check(_count(deck, id) >= _count(want, id), "the run's deck holds " + id)
	check(run.state["star_set"]["set"] == 2, "the run keeps its set")
	check(run.run_synergies()[0] == db.constellations[OWN + "_set2"]["focus"], "rewards lean to the set's plan first: %s" % [run.run_synergies()])
	check(prog.starting_deck(CHAMP) == want, "the deck page shows the same deck")
	check(StarSets.worn(db, run.state) == {"base:veyra": "set_base--veyra_2"}, "and the set's own battle effect: %s" % [StarSets.worn(db, run.state)])
	completed = true

func test_the_set_changes_what_the_champion_page_says():
	var plain = ChampionGuide.deck_cards(db, CHAMP)
	var other = ChampionGuide.deck_cards(db, CHAMP, OWN + "_set2")
	check(plain != other and other.has("base:set_veyra_2"), "the deck summary follows the set")
	check(ChampionGuide.plan(db, CHAMP, OWN + "_set2")[0]["title"].contains(db.constellations[OWN + "_set2"]["name"]), "the plan names it first")
	completed = true

func test_spare_stars_are_never_guests():
	check(not GuestStars.is_portable(db, "base:star_veyra_set2_3"), "a spare star is not offered to other champions")
	completed = true

func test_a_set_wears_its_own_effect_only_in_its_battle():
	Painted.worn = {"base:veyra": "no_such_painting"}
	check(Painted.champion_element("base:veyra") == "lvl_base--veyra", "without a painting the champion's emblem stands")
	Painted.worn = {"base:veyra": "set_base--veyra_2"}
	check(Painted.champion_element("base:veyra") == "set_base--veyra_2", "with one it is worn")
	Painted.worn = {}
	check(Painted.champion_element("base:veyra") == "lvl_base--veyra", "and it comes off again")
	completed = true

# ---------- the page ----------

func _find(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion() and n.is_visible())
	return all[-1] if not all.is_empty() else null

func test_choosing_a_set_on_the_page():
	var ui = make_ui(2412)
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.show_constellation(CHAMP)
	check(_find(ui, "StarSetButton").text.contains("Set 1"), "the button names the set in play")
	var again = [0]
	var panel = Picker.open(ui.menus, CHAMP, func(): again[0] += 1)
	check(panel.find_child("StarSetPlay", true, false).disabled, "the set in play can't be chosen again")
	var tab = panel.find_child("StarSetTab_3", true, false)
	tab.pressed.emit()
	check(ui.progression.active_constellation(CHAMP) == OWN, "looking at a set changes nothing")
	check(panel.find_child("SetStar_s6", true, false) != null and panel.find_child("StarSetIn", true, false) != null, "it shows every star and the deck changes")
	panel.find_child("StarSetPlay", true, false).pressed.emit()
	check(ui.progression.active_constellation(CHAMP) == OWN + "_set3" and again[0] == 1, "PLAY THIS SET chooses it")
	ui.free()
	completed = true

func test_no_change_during_an_adventure():
	var ui = make_ui(2413)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", CHAMP, 42)
	var panel = Picker.open(ui.menus, CHAMP, func(): pass, OWN + "_set2")
	check(panel.find_child("StarSetPlay", true, false).disabled, "a run under way keeps its set")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

# ---------- the stars ----------

const EVENTS = ["round_start", "round_end", "spell_cast", "card_played", "ally_attacks", "ally_blocks", "ally_kills", "ally_strikes_nexus",
	"ally_survives_damage", "ally_equipped", "ally_countdown_completes", "card_drawn", "card_discarded", "card_created", "you_heal",
	"nexus_overheals", "nexus_damaged", "enemy_attacks", "enemy_plays", "you_steal", "enemy_frostbitten", "foreseen", "champion_levels_up"]

func _fire(g, trigger, info):
	g._fire_powers(0, trigger, info)
	g._resolve_events()
	g._check_deaths()
	g._settle()
	var picks = 0
	while not g.choices.is_empty() and picks < 20:
		picks += 1
		if not g.apply({"type": "choose", "player": int(g.choices[0].get("player", 0)), "index": 0}):
			break

# All six stars of every spare set together, with the set's own card on the table: nothing fails, nothing loops.
func test_every_spare_set_runs_cleanly():
	var d = runner.bundled_db()
	var bad = []
	var n = 0
	for id in d.constellations:
		var c = d.constellations[id]
		if not c.has("set"):
			continue
		n += 1
		var powers = []
		for node in c["nodes"]:
			if node["kind"] == "star":
				powers.append_array(node["effect"].get("powers", []))
		var g = Combat.new(d, 7)
		var deck = StarSets.deck_list(d, c["champion"], id)
		g.setup({"player": {"cards": deck, "powers": powers}, "enemy": {"cards": deck}, "rules": Combat.RULES})
		g.apply({"type": "mulligan", "player": 0, "indices": []})
		g.apply({"type": "mulligan", "player": 1, "indices": []})
		var hero = g.summon(0, d.champions[c["champion"]]["card"])
		var own = c["deck"]["in"].keys().filter(func(x): return str(d.cards[x].get("star_set", "")) != "")[0]
		if d.cards[own]["type"] == "unit":
			g.summon(0, own)
		g.summon(1, "base:troll")
		g.summon(1, "base:recruit")
		var unit = hero["uid"] if hero != null else -1
		for t in EVENTS:
			_fire(g, t, {"event_unit": unit, "event_card": own, "amount": 1})
		if g.error != "":
			bad.append("%s: %s" % [id, g.error])
	check(n == 2 * d.champions.size(), "two spare sets for each champion (%d)" % n)
	check(bad.is_empty(), "every star of every spare set runs: " + str(bad.slice(0, 6)))
	completed = true

# A kill names the unit that did it, and a fallen unit still counts as the equipped ally it was.
func test_conditions_ask_the_right_unit():
	var g = make_game()
	var troll = g.summon(0, "base:troll")
	var foe = g.summon(1, "base:recruit")
	var giant = {"type": "event_unit_subtype", "subtype": "giant"}
	var ctx = {"player": 0, "event_unit": troll["uid"], "event_card": "base:recruit"}
	check(Effects.condition(g, giant, ctx), "the killer is asked, not the one it killed")
	ctx = {"player": 0, "event_unit": foe["uid"], "event_card": "base:troll"}
	check(not Effects.condition(g, giant, ctx), "a giant that fell to a recruit is no giant kill")
	var worn = {"type": "compare", "left": {"stat": "equipped", "of": "event_unit"}, "op": ">=", "right": 1}
	check(Effects.condition(g, worn, {"player": 0, "event_unit": -1, "event_card": "base:recruit", "event_equip": "base:iron_edge"}), "it died carrying a blade")
	check(not Effects.condition(g, worn, {"player": 0, "event_unit": -1, "event_card": "base:recruit", "event_equip": ""}), "it died empty-handed")
	completed = true

# On Nightmares the enemies are a little stronger against a spare set, by the stars that are lit; your side never
# changes, and a champion's own set meets the enemies it always met (AdventureRun.SPARE_SET_ANSWER).
func test_enemies_answer_a_spare_set():
	var kept = AdventureRun.SPARE_SET_ANSWER
	var kept_own = AdventureRun.OWN_SET_ANSWER
	for rows in kept.values():
		for k in rows:
			check(rows[k] >= 0, "enemies only ever gain (%s)" % k)
	AdventureRun.SPARE_SET_ANSWER = {"boosted": {"normal": 0, "nightmare": 8}, "balanced": {"normal": 0, "nightmare": 8}}
	AdventureRun.OWN_SET_ANSWER = {"boosted": {"normal": 0, "nightmare": 0}, "balanced": {"normal": 0, "nightmare": 0}}
	var spare = StarSets.for_run(db, OWN + "_set2")
	var gained = []
	for adv in ["base:adv_ashen_road", "base:adv_nightmare_ashen_road"]:
		for lit in [0, 3, 6]:
			var run = AdventureRun.new(db)
			run.start(adv, CHAMP, 5, {})
			run.state["powers"] = range(1, lit + 1).map(func(n): return "base:star_veyra_%d" % n)
			var own = run.stars_answer()
			run.state["star_set"] = spare
			var with_spare = run.stars_answer()
			check(own["nexus"] == with_spare["nexus"], "the same Nexus either way")
			gained.append(with_spare["power"] - own["power"])
	check(gained == [0, 0, 0, 0, 4, 8], "Nightmares only, by the stars that are lit: " + str(gained))
	AdventureRun.SPARE_SET_ANSWER = kept
	AdventureRun.OWN_SET_ANSWER = kept_own
	completed = true

# Balanced answers a champion's own six stars, raised on 27 Dec 2026, with stronger enemies; Power Fantasy (on which the
# ratings are measured), easy roads and spare sets do not (AdventureRun.OWN_SET_ANSWER).
func test_balanced_enemies_answer_a_champions_own_set():
	var spare = StarSets.for_run(db, OWN + "_set2")
	var powers = {}
	for setting in ["base:power_heroic", ""]:
		for adv in ["base:adv_ashen_road", "base:adv_crown_of_ash", "base:adv_nightmare_ashen_road"]:
			for lit in [0, 3, 6]:
				var run = AdventureRun.new(db)
				run.start(adv, CHAMP, 5, {})
				run.state["power_fantasy"] = setting
				run.state["powers"] = range(1, lit + 1).map(func(n): return "base:star_veyra_%d" % n)
				powers["%s %s %d" % [setting, adv, lit]] = run.stars_answer()["power"]
				if lit == 6:
					run.state["star_set"] = spare
					var plain = "nightmare" if "nightmare" in adv else "normal"
					check(run.stars_answer()["power"] == AdventureRun.SPARE_SET_ANSWER["boosted" if setting else "balanced"][plain], "a spare set keeps its own answer: " + adv)
	for key in powers:
		var full = 0 if key.begins_with("base:") or "adv_ashen_road" in key else 24   # the Ashen Road has two stars
		check(powers[key] == int(round(full * int(key.get_slice(" ", 2)) / 6.0)), "%s: %d" % [key, powers[key]])
	completed = true
