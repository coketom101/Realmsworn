extends SceneTree
# How often the AI ends a round holding a card it could have played: for each round of each game it notes the
# mana left at the moment both sides pass and whether a card in hand was playable then. High numbers mean the AI
# passes too early (or over-values holding cards).
# godot --headless --path . -s tools/ai/wasted_mana.gd -- [champs=late|new|base|a,b] [games=N] [ai=<script>]
#   [level=normal] [shard=i/n] [-v]
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const Rates = preload("res://tools/ai/play_rates.gd")
const Versus = preload("res://tools/ai/new_champions_ai.gd")

func _initialize():
	var args = OS.get_cmdline_user_args()
	var ai = load("res://src/ai/ai_player.gd")
	var games = 6
	var level = "normal"
	var shard = [0, 1]
	var champs = "late"
	for a in args:
		if a.begins_with("ai="):
			ai = load(a.substr(3))
		elif a.begins_with("games="):
			games = int(a.substr(6))
		elif a.begins_with("level="):
			level = a.substr(6)
		elif a.begins_with("champs="):
			champs = a.substr(7)
		elif a.begins_with("shard="):
			var parts = a.substr(6).split("/")
			shard = [int(parts[0]), int(parts[1])]
	var db = CardDB.new()
	db.load_pack("res://content/base")
	load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db)
	var field = db.champions.keys().filter(func(id): return id.begins_with("base:"))
	field.sort()
	var tested = []
	match champs:
		"late":
			tested = Rates.champion_ids_in(db, Rates.LATE_FILES)
		"new":
			tested = Versus.new_champion_ids(db)
		"base":
			tested = field.duplicate()
		_:
			tested = Array(champs.split(","))
	var rounds = 0
	var wasted_rounds = 0
	var wasted_mana = 0
	var by_card = {}
	for n in range(tested.size()):
		if n % shard[1] != shard[0]:
			continue
		var champ = tested[n]
		var cw = 0
		var cr = 0
		for i in range(games):
			var other = field[(n * 5 + i * 7 + 1) % field.size()]
			var seat = i % 2
			var g = Combat.new(db, 700 + n * 31 + i)
			var decks = [db.champions[champ]["starter_deck"], db.champions[other]["starter_deck"]]
			if seat == 1:
				decks.reverse()
			g.setup({"player": {"deck": decks[0], "nexus": 20}, "enemy": {"deck": decks[1], "nexus": 20}, "rules": Combat.RULES})
			var bots = [ai.new("auto", level), ai.new("auto", level)]
			var steps = 0
			var last_round = -1
			while g.phase != "over" and g.error == "" and steps < 3000:
				steps += 1
				var p = g.priority
				if g.phase == "mulligan":
					p = 0 if not g.players[0]["mulligan_done"] else 1
				var action = bots[p].choose(g, p)
				# The tested side passing on an empty stack in the main phase with a card it could play.
				if p == seat and g.phase == "main" and g.stack.is_empty() and g.attacks.is_empty() and action.get("type", "") == "pass" \
						and g.round_num != last_round and g.passes >= 1:
					last_round = g.round_num
					cr += 1
					var could = []
					for hi in range(g.players[seat]["hand"].size()):
						if g.can_play(seat, hi):
							could.append(g.players[seat]["hand"][hi])
					if not could.is_empty():
						cw += 1
						wasted_mana += int(g.players[seat]["mana"])
						for cid in could:
							var b = db.base_of(db.strip_mods(cid))
							by_card[b] = int(by_card.get(b, 0)) + 1
				if not g.apply(action):
					break
		rounds += cr
		wasted_rounds += cw
		if args.has("-v"):
			print("%s: %d of %d round ends with a playable card held" % [champ, cw, cr])
	var rows = []
	for k in by_card:
		rows.append([by_card[k], k])
	rows.sort()
	rows.reverse()
	for r in rows.slice(0, 30):
		print("%4d  %-40s %s" % [r[0], r[1], str(db.cards.get(r[1], {}).get("text", "")).left(90)])
	print("TOTAL %d of %d round ends (%.1f%%) passed with a playable card, %.1f mana left on those" % [wasted_rounds, rounds,
		100.0 * wasted_rounds / max(1, rounds), float(wasted_mana) / max(1, wasted_rounds)])
	quit()
