extends "res://tests/suite.gd"
# Overhaul Phase 2 relics (tools/relics_batch2.py, 2026-12-06): ~300 new universal relics split over every bundled pack
# (keyword givers and twists, a common/rare/epic ladder, synergy-gated offers), ~30 legendaries that only drop from
# Nightmare final bosses, secret bosses and the Weekly Cache's top tier, and 24 dull relics rewritten.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Vault = preload("res://src/progression/vault.gd")
const Effects = preload("res://src/engine/effects.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

const FILES = {
	"base": "res://content/base/relics/relics_batch2.json",
	"expansion1": "res://content/packs/expansion1/relics/relics_batch2.json",
	"beyond": "res://content/packs/beyond/relics/relics_batch2.json",
	"astra_torment": "res://content/packs/astra_torment/relics/relics_batch2.json",
	"astra_elight": "res://content/packs/astra_elight/relics/relics_batch2.json",
	"astra_rev": "res://content/packs/astra_rev/relics/relics_batch2.json",
}
const COUNTS = {"base": 85, "expansion1": 50, "beyond": 105, "astra_torment": 20, "astra_elight": 20, "astra_rev": 20}
const UPGRADED = ["whetstone", "sturdy_boots", "old_tome", "anvil_heart", "hourglass", "rime_pin", "scar_salve",
	"chalk_circle", "leather_strap", "masons_level", "grave_lily", "motheaten_page", "tinkers_pouch", "feather_charm",
	"borrowed_purse", "banked_coals", "gardeners_shears", "heralds_horn", "briar_bracer", "omen_candle", "brood_jar",
	"order_charter", "splitting_maul", "phantom_quiver"]

# A fresh bundled db per test (never kept in a static: the full suite runs close to the CI runner's memory limit).
func _db():
	return runner.bundled_db()

func _batch(pack):
	var f = FileAccess.open(FILES[pack], FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	return data["relics"]

func _all_new():
	var out = []
	for pack in FILES:
		out.append_array(_batch(pack))
	return out

func test_every_new_relic_is_valid_and_universal():
	var d = _db()
	var v = Validator.new(d)
	var rarities = {}
	for pack in FILES:
		var list = _batch(pack)
		check(list.size() == COUNTS[pack], "%s has %d new relics (got %d)" % [pack, COUNTS[pack], list.size()])
		for r in list:
			check(str(r["id"]).begins_with(pack + ":"), "%s carries its pack prefix" % r["id"])
			check(d.relics.has(r["id"]), "%s is loaded" % r["id"])
			var problems = v.validate("relics", r)
			check(problems.is_empty(), "%s is valid: %s" % [r["id"], str(problems)])
			check(r.get("universal", false) and str(r.get("champion", "")) == "", "%s is a universal relic" % r["id"])
			rarities[r["rarity"]] = int(rarities.get(r["rarity"], 0)) + 1
	check(int(rarities.get("legendary", 0)) >= 28 and int(rarities.get("legendary", 0)) <= 32, "about 30 legendaries: %s" % str(rarities))
	check(int(rarities.get("common", 0)) > 50 and int(rarities.get("rare", 0)) > 80 and int(rarities.get("epic", 0)) > 50, "a full rarity ladder: %s" % str(rarities))
	completed = true

func test_every_new_relic_has_a_picture():
	for r in _all_new():
		check(ArtFolder.find("relics", r["id"]) != "", "%s has a picture" % r["id"])
	completed = true

func test_dull_relics_were_rewritten():
	var d = _db()
	for id in UPGRADED:
		var r = d.relics.get("base:relic_" + id, {})
		check(not r.is_empty(), "base:relic_%s exists" % id)
		check(not r.get("abilities", []).is_empty() or r.has("after_win") or r.has("start_bonus"), "%s does something" % id)
	completed = true

func test_universal_relics_join_every_adventure_pool():
	var d = _db()
	var run = AdventureRun.new(d)
	run.start("base:adv_iron_march", "base:champ_veyra", 4)
	var pool = run._pool("relic", "")
	for pack in FILES:
		var some = _batch(pack).filter(func(r): return r["rarity"] != "legendary")
		check(pool.has(some[0]["id"]), "%s relics are offered in a base adventure" % pack)
	completed = true

func test_legendaries_only_in_legendary_offers():
	var d = _db()
	var seen_legendary = false
	for s in range(30):
		var run = AdventureRun.new(d)
		run.start("base:adv_iron_march", "base:champ_veyra", 50 + s)
		for id in run._roll_choices("relic", 3, "", [], "epic"):
			if run.is_legendary_relic(id):
				seen_legendary = true
	check(not seen_legendary, "ordinary relic offers never hold a legendary")
	var run = AdventureRun.new(d)
	run.start("base:adv_iron_march", "base:champ_veyra", 7)
	var leg = run._roll_choices("relic", 3, "", [], "legendary")
	check(leg.size() == 3 and leg.all(func(id): return run.is_legendary_relic(id)), "a legendary offer holds only legendaries: " + str(leg))
	check(run.legendary_relics().size() >= 30, "every universal legendary is in the legendary source")
	completed = true

func _offers_after_win(d, adv, node, champ = "base:champ_kael"):
	var run = AdventureRun.new(d)
	run.start(adv, champ, 5)
	run.state["node"] = node
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 3, "history": []}
	var offers = []
	run.finish_combat(0, 12)
	var guard = 0
	while run.state["status"] == "reward" and guard < 12:
		guard += 1
		offers.append(run.state["offer"].duplicate(true))
		if not run.choose_reward(0):
			break
	return {"run": run, "offers": offers}

func _legendary_offer(got):
	for o in got["offers"]:
		if o["kind"] == "relic" and not o["options"].is_empty() and o["options"].all(func(id): return got["run"].is_legendary_relic(id)):
			return o
	return {}

func _final_boss(d, adv):
	for n in d.adventures[adv]["nodes"]:
		if n["type"] == "boss" and n.get("next", []).is_empty() and not n.get("secret_boss", false):
			return n["id"]
	return ""

func test_nightmare_final_boss_drops_a_legendary_choice():
	var d = _db()
	var adv = "base:adv_nightmare_ashen_road"
	var got = _offers_after_win(d, adv, _final_boss(d, adv))
	var o = _legendary_offer(got)
	check(not o.is_empty() and o["options"].size() == 3, "a Nightmare final boss offers 3 legendaries: " + str(got["offers"].map(func(x): return x["kind"])))
	completed = true

func test_secret_boss_drops_a_legendary_choice():
	var d = _db()
	var adv = ""
	var node = ""
	for id in ["base:adv_iron_march", "base:adv_frostmere"]:
		for n in d.adventures[id]["nodes"]:
			if n.get("secret_boss", false):
				adv = id
				node = n["id"]
	check(node != "", "a normal adventure has a secret boss")
	var got = _offers_after_win(d, adv, node)
	check(not _legendary_offer(got).is_empty(), "a secret boss offers legendaries")
	completed = true

func test_normal_final_boss_does_not():
	var d = _db()
	var adv = "base:adv_frostmere"
	var got = _offers_after_win(d, adv, _final_boss(d, adv))
	check(_legendary_offer(got).is_empty(), "an ordinary final boss offers no legendary")
	check(got["run"].state["status"] == "won", "and the adventure still ends")
	completed = true

func test_weekly_cache_top_tier_offers_legendaries():
	var d = _db()
	var p = SaveSystem.new().new_profile("t")
	var prog = Progression.new(d, p)
	var v = Vault.new(d, p, prog, null)
	var top = v.rules()["tiers"].back()
	check(top.get("relic_choice", {}).get("min_rarity", "") == "legendary", "the top tier holds a legendary choice")
	var rng = Vault.Rng.new(3)
	var opts = v.relic_options(rng, 3, "legendary")
	check(opts.size() == 3 and opts.all(func(id): return d.relics[id]["rarity"] == "legendary"), "legendary picks: " + str(opts))
	var rares = v.relic_options(rng, 40, "rare")
	check(not rares.any(func(id): return d.relics[id]["rarity"] == "legendary"), "lower tiers never hand out a legendary")
	completed = true

func test_requires_gate_pack_keyword_relics():
	var d = _db()
	var gated = _all_new().filter(func(r): return not r.get("requires", []).is_empty())
	check(gated.size() >= 40, "pack keyword relics are gated on the deck (%d)" % gated.size())
	var run = AdventureRun.new(d)
	run.start("base:adv_iron_march", "base:champ_veyra", 4)
	var blocked = gated.filter(func(r): return run.why_no_relic(r["id"]) != "")
	check(blocked.size() > gated.size() / 2, "most are not offered to a deck without their cards (%d of %d)" % [blocked.size(), gated.size()])
	completed = true

# Every new and rewritten relic sits in a short battle: no engine error, and most of them fire.
func _decks(d):
	var out = {}
	var run = AdventureRun.new(d)
	run.start("base:adv_iron_march", "base:champ_veyra", 4)
	var ids = d.champions.keys()
	ids.sort()
	for c in ids:
		var deck_id = d.champions[c].get("starter_deck", "")
		if d.decks.has(deck_id):
			out[c] = d.deck_list(deck_id)
	return {"run": run, "decks": out}

func _deck_for(r, kit):
	var run = kit["run"]
	var decks = kit["decks"]
	var pack = str(r["id"]).get_slice(":", 0)
	var fallback = ""
	for c in decks:
		run.state["deck"] = decks[c]
		run.state["champion"] = c
		var ok = true
		for q in r.get("requires", []):
			if q.has("deck") and run.deck_tag_count(q["deck"]) < int(q.get("at_least", 1)):
				ok = false
		var syn = r.get("synergy", {})
		if ok and not syn.is_empty() and run.deck_tag_count(syn.get("deck", "")) >= int(syn.get("at_least", 1)):
			return decks[c]
		if ok and fallback == "" and (str(c).begins_with(pack + ":") or pack == "base"):
			fallback = c
	if fallback == "":
		fallback = "base:champ_veyra"
	return decks[fallback]

func test_every_new_relic_runs_in_a_battle():
	var d = _db()
	var kit = _decks(d)
	var list = _all_new()
	for id in UPGRADED:
		list.append(d.relics["base:relic_" + id])
	var fired = 0
	var quiet = []
	var enemy = kit["decks"]["base:champ_kael"]
	for i in range(list.size()):
		var r = list[i]
		var g = Combat.new(d, 100 + i)
		g.setup({"player": {"cards": _deck_for(r, kit), "powers": [r["id"]], "nexus": 30},
			"enemy": {"cards": enemy, "nexus": 30}})
		var bots = [AIPlayer.new("midrange", "easy"), AIPlayer.new("midrange", "easy")]
		var steps = 0
		while g.phase != "over" and g.error == "" and g.round_num <= 7 and steps < 600:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[p].choose(g, p)):
				break
		check(g.error == "", "%s plays without an engine error: %s" % [r["id"], g.error])
		var hit = g.players[0]["uses"].keys().any(func(k): return str(k).begins_with(str(r["id"]) + ":"))
		if hit or r.get("abilities", []).is_empty():
			fired += 1
		else:
			quiet.append(r["id"])
	check(fired * 100 >= list.size() * 85, "most relics fire in a short battle (%d of %d); quiet: %s" % [fired, list.size(), str(quiet)])
	if not quiet.is_empty():
		print("  relics that did not fire in their test battle: ", quiet)
	completed = true

func _relic_game(d, relic):
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var g = Combat.new(d, 21)
	g.setup({"player": {"cards": filler, "powers": [relic], "nexus": 20}, "enemy": {"cards": filler, "nexus": 20}, "sandbox": true})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func test_keyword_twists_and_healing_relics_do_what_they_say():
	var d = _db()
	# Plague Bell: Corrupted enemies take 1 more at Round Start.
	var g = _relic_game(d, "base:relic_plague_bell")
	var u = g.summon(1, "base:recruit")
	u["health"] = 9
	u["keywords"].append("corrupted")
	g._start_round()
	check(u["damage"] == 2, "a Corrupted enemy takes 2 at Round Start with the Plague Bell: %d" % u["damage"])
	# Heart of the Eternal Light: healing your Nexus deals that much to the enemy Nexus.
	g = _relic_game(d, "astra_elight:relic_heart_of_the_light")
	g.players[0]["nexus"] = 10
	var enemy = g.players[1]["nexus"]
	Effects.run_list(g, [{"op": "heal", "target": "own_nexus", "amount": 3}], {"player": 0, "source": -1})
	g._settle()
	check(g.players[0]["nexus"] == 13 and g.players[1]["nexus"] == enemy - 3, "3 healed, 3 dealt: %d" % g.players[1]["nexus"])
	# Cracked Mirror: your Nexus takes damage, the enemy Nexus takes 1.
	g = _relic_game(d, "astra_torment:relic_cracked_mirror")
	enemy = g.players[1]["nexus"]
	g.damage_nexus(0, 2)
	g._settle()
	check(g.players[1]["nexus"] == enemy - 1, "the mirror strikes back")
	completed = true
