extends "res://tests/suite.gd"
# Keyword buffs (overhaul Phase 3, rules 4 = Combat.KW_RULES, 2026-12-06): the keywords that played far below their cost got stronger
# (tools/keyword_sim.gd measured them; tools/keyword_buffs.py writes the keyword texts and abilities). Battles
# started under older rules keep the old keywords (Combat.rules; a keyword's "abilities_before").

const NEW = Combat.KW_RULES
const OLD = Combat.KW_RULES - 1

func _game(rules = NEW):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _put(g, p, id, kws = []):
	var u = runner.put(g, p, id)
	for kw in kws:
		u["keywords"].append(kw)
	return u

func test_rules_version_three():
	check(Combat.RULES >= Combat.KW_RULES, "keyword buffs raised the rules version")
	check(_game().rules == NEW and _game(OLD).rules == OLD, "a battle keeps the rules it started with")
	completed = true

func test_fearsome_and_brash_need_four():
	for rules in [OLD, NEW]:
		var g = _game(rules)
		var three = _put(g, 1, "base:horror")   # 3|3
		var scary = _put(g, 0, "base:recruit", ["fearsome"])
		var brash = _put(g, 0, "base:recruit", ["brash"])
		check(g.can_block(three, scary) == (rules == OLD), "a 3-Power unit blocks Fearsome only under old rules (%d)" % rules)
		check(g.can_block(three, brash) == (rules == OLD), "a 3-Health unit blocks Brash only under old rules (%d)" % rules)
		var big = _put(g, 1, "base:brute")   # 4|4
		check(g.can_block(big, scary) and g.can_block(big, brash), "4|4 blocks both")
	completed = true

func test_challenger_strikes_its_pick_first():
	for rules in [OLD, NEW]:
		var g = _game(rules)
		var duelist = _put(g, 0, "base:brute", ["challenger"])   # 4|4
		var target = _put(g, 1, "base:horror")   # 3|3
		target["power"] = 5
		runner.fight(g, duelist, target, true)
		check(g.find_unit(target["uid"]) == null, "the challenged unit dies (%d)" % rules)
		check((g.find_unit(duelist["uid"]) != null) == (rules == NEW), "the Challenger strikes first and lives only under the new rules")
	completed = true

func test_overwhelm_hits_harder():
	var g = _game(NEW)
	runner.fight(g, _put(g, 0, "base:brute"), _put(g, 1, "base:recruit"))   # 4 into 2|1: 3 excess + 1
	check(g.players[1]["nexus"] == 16, "excess 3 plus 1: " + str(g.players[1]["nexus"]))
	g = _game(NEW)
	runner.fight(g, _put(g, 0, "base:brute"))
	check(g.players[1]["nexus"] == 15, "an unblocked Overwhelm unit deals 4 + 1")
	g = _game(OLD)
	runner.fight(g, _put(g, 0, "base:brute"), _put(g, 1, "base:recruit"))
	check(g.players[1]["nexus"] == 17, "old rules: only the excess")
	completed = true

func test_fury_formidable_regeneration():
	var g = _game(NEW)
	var wolf = _put(g, 0, "base:brute", ["fury"])
	runner.fight(g, wolf, _put(g, 1, "base:recruit"))
	check(wolf["power"] == 6 and wolf["health"] == 6, "Fury +2|+2 on a kill")
	g = _game(NEW)
	var wall = _put(g, 0, "base:shieldbearer", ["formidable"])   # 1|4
	runner.fight(g, wall)
	check(g.players[1]["nexus"] == 16 and wall["health"] == 5, "Formidable strikes for its Health, then grows +0|+1")
	g = _game(NEW)
	var troll = _put(g, 0, "base:brute", ["regeneration"])
	troll["damage"] = 2
	g.apply({"type": "pass", "player": 0})
	g.apply({"type": "pass", "player": 1})
	check(troll["damage"] == 0 and troll["health"] == 5, "Regeneration heals and grows +0|+1 at Round Start")
	completed = true

func test_vulnerable_takes_more():
	var g = _game(NEW)
	var weak = _put(g, 1, "base:brute", ["vulnerable"])
	g.damage_unit(weak, 1, true)
	check(weak["damage"] == 2, "Vulnerable takes 1 more damage")
	g = _game(OLD)
	weak = _put(g, 1, "base:brute", ["vulnerable"])
	g.damage_unit(weak, 1, true)
	check(weak["damage"] == 1, "old rules: no extra damage")
	completed = true

func test_attune_augment_hallowed():
	var g = _game(NEW)
	g.players[0]["spell_mana"] = 0
	_put(g, 0, "base:star_novice")   # 1|1 Attune, Fated
	check(g.players[0]["spell_mana"] == 2, "Attune gives 2 spell mana")
	var tinker = _put(g, 0, "base:recruit", ["augment"])
	g.create_in_hand(0, "base:spark")
	check(tinker["power"] == 3 and tinker["health"] == 2, "Augment +1|+1 per created card")
	var saint = _put(g, 0, "base:recruit", ["hallowed"])
	var ally = _put(g, 0, "base:recruit")
	g.damage_unit(saint, 5, true)
	g._check_deaths()
	check(ally["power"] == 3 and ally["power_temp"] == 0, "Hallowed gives +1|+0 for good")
	completed = true

func test_gloom_wakes_at_half():
	var g = _game(NEW)
	g.players[0]["max_nexus"] = 30
	g.players[0]["nexus"] = 15
	var mourn = _put(g, 0, "base:recruit", ["gloom"])
	check(g.power_of(mourn) == 4, "Gloom wakes at half of a 30 Nexus")
	g.players[0]["nexus"] = 16
	check(g.power_of(mourn) == 2, "and sleeps above it")
	g = _game(OLD)
	g.players[0]["max_nexus"] = 30
	g.players[0]["nexus"] = 15
	mourn = _put(g, 0, "base:recruit", ["gloom"])
	check(g.power_of(mourn) == 2, "old rules: only at 10")
	completed = true

func test_lurk_grows_in_deck():
	var g = _game(NEW)
	g.players[0]["deck"].push_front("base:reed_stalker")
	g.players[0]["hand"] = ["base:reed_stalker"]
	runner.fight(g, _put(g, 0, "base:recruit"))
	check(db.mods_of(g.players[0]["hand"][0])["p"] == 1, "Lurk in hand grows")
	check(g.players[0]["deck"].any(func(id): return db.base_of(id) == "base:reed_stalker" and db.mods_of(id)["p"] == 1), "Lurk in the deck grows too")
	completed = true

func test_evolve_counts_itself():
	var g = _game(NEW)
	var mimic = _put(g, 0, "base:recruit", ["evolve", "tough", "elusive"])
	_put(g, 0, "base:recruit", ["fury", "challenger"])
	g._check_evolve()
	check(mimic.get("evolved", false) and mimic["power"] == 4, "5 keywords with its own")
	completed = true

func test_fated_every_time():
	var g = _game(NEW)
	var hero = _put(g, 0, "base:brute", ["fated"])   # 4|4; Spark is a Burst spell (it resolves at once)
	for i in range(2):
		g.players[0]["hand"] = ["base:spark"]
		g.players[0]["mana"] = 10
		g.priority = 0
		check(g.apply({"type": "play", "player": 0, "index": 0, "target": hero["uid"]}), "spell on the Fated unit")
	check(hero["power"] == 6, "Fated grew twice this round: " + str(hero["power"]))
	completed = true

func test_ability_keywords_and_old_rules():
	for rules in [OLD, NEW]:
		var g = _game(rules)
		var champ = _put(g, 0, "base:kael")
		var shout = _put(g, 0, "base:recruit", ["warcry"])
		check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": champ["uid"]}]}), "champion attacks")
		g._resolve_events()
		if rules == NEW:
			check(shout["power"] == 3 and shout["health"] == 2 and shout["power_temp"] == 0, "Warcry is for good now")
		else:
			check(shout["power_temp"] == 1, "old rules: this round only")
	var g = _game(NEW)
	var champ = _put(g, 0, "base:kael")
	g.players[0]["hand"] = ["base:kael"]
	var herald = _put(g, 0, "base:recruit", ["inspire"])
	g._queue_unit(herald, "on_summon", {})
	g._resolve_events()
	check(champ["power"] > db.cards["base:kael"]["power"], "Inspire grows the champion in play")
	check(db.mods_of(g.players[0]["hand"][0])["p"] == 1 or g.players[0]["hand"][0] != "base:kael", "and the one in hand")
	completed = true

func test_keyword_texts():
	check(db.keywords["fearsome"]["text"].contains("4 or more Power"), "Fearsome text names the new number")
	check(db.keywords["warcry"].has("abilities_before"), "old abilities kept for old battles")
	completed = true

func test_power_fantasy_keyword_rules():
	const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
	for rules in [OLD, NEW]:
		var g = Combat.new(db, 3)
		var filler = []
		for i in range(30):
			filler.append("base:recruit")
		g.setup({"rules": rules, "power_fantasy": "base:power_story", "player": {"cards": filler}, "enemy": {"cards": filler}})
		var mine = g.players[0]["kw_rules"]["allies"]
		check((mine.get("impact.damage", 0) == 1) == (rules == NEW), "Story makes your Impact stronger under the new rules (%d)" % rules)
		check(g.players[1]["kw_rules"]["allies"].is_empty(), "never the enemy's")
	check(PowerFantasy.summary(db, "base:power_story").contains("stronger keywords"), "the settings summary says so")
	check(PowerFantasy.side(db, "base:power_normal", "player")["keyword_rules"].is_empty(), "Normal changes no keyword")
	completed = true
