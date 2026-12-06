extends SceneTree
# Balance tool for archetype foes (content kind "foes", src/adventure/foes.gd): plays bot battles of a spread of
# champions against every foe, with and without the foe's powers, and against the authored enemies of the adventures
# in the same tiers, then reports win rate, rounds and Nexus lost per foe, per archetype and per tier.
# godot --headless --path . -s tools/foe_sim.gd -- [battles=N] [champs=N] [level=N] [stars=N] [only=part,part]
#     [power=story|normal|heroic] [enemy=weaker|printed] [nopowers] [authored] [packs] [out=path]
#   packs: load the bundled packs too (their foes; champions stay the base roster)
#   battles: battles per champion per foe (default 2); champs: how many champions (default 8, spread over the roster)
#   level / stars: the champions' level rewards and main stars 1..N (default level 1, no stars)
#   only: foes whose id contains one of these parts; nopowers: skip the without-powers comparison
#   authored: also play the authored encounter/elite enemies of the base adventures (the old enemies) per tier
#   ai=easy|normal|hard: the enemy AI level (default normal); player_ai=<script> / enemy_ai=<script>: another AI
#   script for that side (e.g. a frozen copy of the old AI, to measure an AI change with the player bot held still)
# The enemy's Nexus is the usual authored Nexus of its tier (TIER_NEXUS) times AdventureRun.NEXUS_MULT for its stop.
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Foes = preload("res://src/adventure/foes.gd")

# Authored enemy Nexus by the low end of a foe's tier range (encounter; elites +3), as the adventures have it.
const TIER_NEXUS = {1: 8, 2: 9, 3: 9, 6: 11, 10: 12}

var db
var prog
var power = "base:power_story"
var strength = 0.85
var enemy_level = "normal"
var player_script = AIPlayer
var enemy_script = AIPlayer

func _initialize():
	var args = OS.get_cmdline_user_args()
	var battles = 2
	var champ_count = 8
	var level = 1
	var stars = -1
	var only = []
	var out_path = ""
	for a in args:
		if a.begins_with("battles="):
			battles = int(a.substr(8))
		elif a.begins_with("champs="):
			champ_count = int(a.substr(7))
		elif a.begins_with("level="):
			level = int(a.substr(6))
		elif a.begins_with("stars="):
			stars = int(a.substr(6))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("out="):
			out_path = a.substr(4)
		elif a.begins_with("power="):
			power = "base:power_" + a.substr(6)
		elif a.begins_with("enemy="):
			strength = load("res://src/engine/power_fantasy.gd").enemy_strength(a.substr(6))
		elif a.begins_with("ai="):
			enemy_level = a.substr(3)
		elif a.begins_with("player_ai="):
			player_script = load(a.substr(10))
		elif a.begins_with("enemy_ai="):
			enemy_script = load(a.substr(9))
	db = CardDB.new()
	db.load_pack("res://content/base")
	if args.has("packs"):   # the bundled packs' foes too (the champions stay the base roster)
		var problems = preload("res://src/packs/pack_manager.gd").new("user://foe_sim_packs", "res://content/packs").load_into(db)
		if not problems.is_empty():
			print("pack problems: ", problems)
	var profile = SaveSystem.new().new_profile("foe_sim")
	prog = Progression.new(db, profile)
	var roster = db.champions.keys().filter(func(id): return id.begins_with("base:"))
	roster.sort()
	var champs = []
	for i in range(champ_count):
		champs.append(roster[(i * 7 + 3) % roster.size()])
	var players = {}
	for c in champs:
		players[c] = _player(c, level, stars)
	var ids = db.foes.keys()
	ids.sort()
	if not only.is_empty():
		ids = ids.filter(func(id): return only.any(func(o): return id.contains(o)))
	var lines = ["# Foe sim", "", "%d champions (level %d, %s stars), %d battles each per foe; Power Fantasy %s, enemy strength %.2f." % [champs.size(), level, str(max(0, stars)), battles, power, strength], "",
		"| Foe | Tiers | Stop | Win % | Rounds | Nexus lost % | Win % without powers |", "|---|---|---|---|---|---|---|"]
	var by_arch = {}
	var by_tier = {}
	for id in ids:
		var f = db.foes[id]
		var stop = f.get("stops", ["encounter"])[0]
		var nexus = _nexus(f, stop)
		var enemy = {"cards": f["cards"], "powers": f.get("powers", []), "personality": f.get("personality", "midrange"), "nexus": nexus}
		var r = _play_all(champs, players, enemy, battles)
		var r0 = {"win": -1.0}
		if not args.has("nopowers"):
			var bare = enemy.duplicate()
			bare["powers"] = []
			r0 = _play_all(champs, players, bare, battles)
		var t = "%d-%d" % [int(f["tiers"][0]), int(f["tiers"][1])]
		lines.append("| %s | %s | %s | %.0f | %.1f | %.0f | %s |" % [f["name"], t, stop, r["win"], r["rounds"], r["lost"], "-" if r0["win"] < 0 else "%.0f" % r0["win"]])
		print("%-34s %-6s %-9s nexus %2d  win %5.1f  rounds %4.1f  lost %4.0f%%  bare win %s%s" % [id.trim_prefix("base:foe_"), t, stop, nexus, r["win"], r["rounds"], r["lost"], "-" if r0["win"] < 0 else "%.0f" % r0["win"], "" if r["errors"].is_empty() else "  ERRORS " + str(r["errors"].slice(0, 2))])
		for key in [str(f.get("archetype", "?")), "tier " + t + " " + stop]:
			var bucket = by_arch if not key.begins_with("tier") else by_tier
			var acc = bucket.get(key, {"n": 0, "win": 0.0, "rounds": 0.0, "lost": 0.0})
			acc["n"] += 1
			acc["win"] += r["win"]
			acc["rounds"] += r["rounds"]
			acc["lost"] += r["lost"]
			bucket[key] = acc
	if args.has("authored"):
		lines.append("")
		lines.append("## Authored enemies of the base adventures (the enemies before foes), by adventure")
		for aid in db.adventures:
			var adv = db.adventures[aid]
			var tier = Foes.tier_of(adv)
			var acc = {"n": 0, "win": 0.0, "rounds": 0.0, "lost": 0.0}
			for n in adv["nodes"]:
				if not ["encounter", "elite"].has(n.get("type", "")) or n.has("secret"):
					continue
				var e = n["enemy"].duplicate(true)
				e["nexus"] = int(round(float(e.get("nexus", 10)) * float(AdventureRun.NEXUS_MULT.get(n["type"], 1.0))))
				var r = _play_all(champs, players, e, max(1, battles / 2))
				acc["n"] += 1
				acc["win"] += r["win"]
				acc["rounds"] += r["rounds"]
				acc["lost"] += r["lost"]
			if acc["n"] > 0:
				var line = "%-36s tier %2d: %d stops, win %5.1f  rounds %4.1f  lost %4.0f%%" % [aid, tier, acc["n"], acc["win"] / acc["n"], acc["rounds"] / acc["n"], acc["lost"] / acc["n"]]
				lines.append("    " + line)
				print("authored " + line)
	for pair in [["Archetypes", by_arch], ["Tiers", by_tier]]:
		lines.append("")
		lines.append("## " + pair[0])
		var keys = pair[1].keys()
		keys.sort()
		for k in keys:
			var acc = pair[1][k]
			var line = "%-26s %2d foes: win %5.1f  rounds %4.1f  lost %4.0f%%" % [k, acc["n"], acc["win"] / acc["n"], acc["rounds"] / acc["n"], acc["lost"] / acc["n"]]
			lines.append("    " + line)
			print(line)
	var all_n = 0
	var all_win = 0.0
	var all_rounds = 0.0
	for k in by_arch:
		all_n += by_arch[k]["n"]
		all_win += by_arch[k]["win"]
		all_rounds += by_arch[k]["rounds"]
	var overall = "overall %d foes: win %5.1f  rounds %4.1f" % [all_n, all_win / max(1, all_n), all_rounds / max(1, all_n)]
	lines.append("")
	lines.append(overall)
	print(overall)
	if out_path != "":
		var fo = FileAccess.open(out_path, FileAccess.WRITE)
		fo.store_string("\n".join(PackedStringArray(lines)) + "\n")
	quit()

func _nexus(f, stop) -> int:
	var lo = int(f["tiers"][0])
	var base = 8
	for k in TIER_NEXUS:
		if lo >= k:
			base = TIER_NEXUS[k]
	if stop == "elite":
		base += 3
	return int(round(base * float(AdventureRun.NEXUS_MULT.get(stop, 1.0))))

# The player side of a champion at a level and star count (as simulate_adventure.gd builds it).
func _player(champ, level, stars) -> Dictionary:
	var fixed = {"level": level}
	if stars >= 0:
		fixed["stars"] = stars
	var b = prog.start_bonuses(champ, fixed)
	var deck_id = db.champions[champ]["starter_deck"]
	var deck = db.deck_list(deck_id)
	deck.append_array(b.get("cards", []))
	for pair in b.get("items", []):
		for i in range(deck.size()):
			if db.base_of(deck[i]) == pair.get("card", ""):
				var id = db.with_item(deck[i], pair.get("item", ""))
				if id != "":
					deck[i] = id
	var nexus = 20 + int(b.get("max_nexus", 0))
	return {"cards": deck, "powers": b.get("powers", []), "nexus": nexus, "max_nexus": nexus}

func _play_all(champs, players, enemy, battles) -> Dictionary:
	var wins = 0
	var games = 0
	var rounds = 0
	var lost = 0.0
	var errors = []
	for c in champs:
		for i in range(battles):
			var g = Combat.new(db, 9000 + i * 131 + games * 17)
			g.setup({"power_fantasy": power, "enemy_strength": strength, "player": players[c].duplicate(true), "enemy": enemy.duplicate(true)})
			var bots = [player_script.new("midrange", "normal"), enemy_script.new(enemy.get("personality", "midrange"), enemy.get("ai_level", enemy_level))]
			var steps = 0
			while g.phase != "over" and g.error == "" and steps < 3000:
				steps += 1
				var p = g.priority
				if g.phase == "mulligan":
					p = 0 if not g.players[0]["mulligan_done"] else 1
				if not g.apply(bots[p].choose(g, p)):
					break
			if g.error != "":
				errors.append(g.error)
			games += 1
			if g.winner == 0:
				wins += 1
				rounds += g.round_num
			lost += 100.0 * float(g.players[0]["max_nexus"] - max(0, g.players[0]["nexus"])) / max(1, g.players[0]["max_nexus"])
	return {"win": 100.0 * wins / max(1, games), "rounds": float(rounds) / max(1, wins), "lost": lost / max(1, games), "errors": errors}
