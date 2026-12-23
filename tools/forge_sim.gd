extends SceneTree
# Balance tool for the Relic Forge (src/progression/relic_forge.gd): bots play starting decks against adventure foes
# with one relic each, on the same seeds, and it prints each relic's wins and how often it fired per battle.
# godot --headless --path . -s tools/forge_sim.gd -- [set=moments|runes|bindings|epics|none] [ids=a,b] [battles=N] [strength=1.3] [shard=i/n]
#   moments: each moment with the rune that suits it (how often moments come: MOMENTS "pace")
#   runes: each rune at three strengths; bindings: each binding on one relic
#   epics: 20 ordinary epic relics to compare with; none: no relic at all
# Several shards at once share the work; every champion of CHAMPS plays, so a deck's own plan doesn't decide the number.
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")

const ROADS = ["base:adv_frostmere", "base:adv_undercity", "base:adv_rift_below", "base:adv_crown_of_ash"]

var db
var foes = []
var champs = []
var strength = 1.3   # enemy strength: high enough that the bots lose about half without a relic

func _initialize():
	var which = "moments"
	var battles = 40
	var shard = [1, 1]
	var ids = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("set="):
			which = a.substr(4)
		elif a.begins_with("ids="):
			ids = Array(a.substr(4).split(","))
		elif a.begins_with("battles="):
			battles = int(a.substr(8))
		elif a.begins_with("strength="):
			strength = float(a.substr(9))
		elif a.begins_with("shard="):
			shard = [int(a.substr(6).get_slice("/", 0)), int(a.substr(6).get_slice("/", 1))]
	db = CardDB.new()
	db.load_pack("res://content/base")
	for road in ROADS:
		var run = AdventureRun.new(db)
		run.start(road, "base:champ_veyra", 1)
		for n in run.adventure()["nodes"]:
			if n["type"] in ["encounter", "elite", "boss"] and n.has("enemy"):
				run.state["node"] = n["id"]
				foes.append(run.encounter_config()["enemy"])
	champs = db.champions.keys()
	champs.sort()
	if ids.is_empty():
		ids = _designs(which)
	for i in range(ids.size()):
		if i % shard[1] == shard[0] - 1:
			_measure(ids[i], battles)
	quit()

func _designs(which) -> Array:
	var out = []
	match which:
		"moments":
			for m in RelicForge.MOMENTS:
				out.append(RelicForge.make_id(m, "siege"))
		"runes":
			for r in RelicForge.RUNES:
				for m in ["hourglass", "tome", "crown"]:
					if RelicForge.why_not_rune(m, r) == "":
						out.append(RelicForge.make_id(m, r))
		"bindings":
			for b in RelicForge.BINDINGS:
				if RelicForge.why_not_binding("standard", ["siege"], b) == "":
					out.append(RelicForge.make_id("standard", "siege", b))
		"epics":
			var all = db.relics.keys().filter(func(id): return db.relics[id].get("rarity", "") == "epic" and db.relics[id].get("universal", false))
			all.sort()
			for i in range(0, all.size(), max(1, all.size() / 20)):
				out.append(all[i])
		"none":
			out.append("")
	return out

func _measure(id, battles):
	var wins = 0
	var rounds = 0
	var fired = 0
	for i in range(battles):
		var foe = foes[(i * 7) % foes.size()].duplicate(true)
		var g = Combat.new(db, 1000 + i * 31)
		g.setup({"player": {"deck": db.champions[champs[(i * 3) % champs.size()]]["starter_deck"], "nexus": 20, "powers": [id] if id != "" else []},
			"enemy": foe, "enemy_strength": strength, "rules": Combat.RULES})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new(foe.get("personality", "midrange"), "normal")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 3000:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.choices.is_empty():
				p = int(g.choices[0].get("player", p))
			if not g.apply(bots[p].choose(g, p)):
				break
		if g.error != "":
			print("ERROR %s: %s" % [id, g.error])
		rounds += g.round_num
		wins += 1 if g.winner == 0 else 0
		for key in g.players[0]["uses"]:
			if id != "" and str(key).begins_with(id + ":"):
				fired += int(g.players[0]["uses"][key]["game"])
	print("%-40s wins %3.0f%%  rounds %.1f  fired %.1f  %s" % [id, 100.0 * wins / battles, float(rounds) / battles, float(fired) / battles,
		db.ability_source(id)["text"] if id != "" else ""])
