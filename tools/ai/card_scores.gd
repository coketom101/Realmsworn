extends SceneTree
# Lists the cards of the 2.1 champions' starting decks that the AI scores as not worth playing on an ordinary
# mid-game board (round 5, six mana, three units a side, its attack token). A card that scores 0 or less is a card
# an enemy holds forever, so each one is either an AI blind spot or a card that needs a special board.
# godot --headless --path . -s tools/ai/card_scores.gd -- [ai=<script>] [all] [only=a,b]
#   all: print every card with its best score, not only the low ones.
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const Versus = preload("res://tools/ai/new_champions_ai.gd")
const FILLER = ["base:recruit", "base:iron_edge", "base:recruit"]

static func board(db):
	var g = Combat.new(db, 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler}, "enemy": {"cards": filler}, "rules": Combat.RULES})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	g.round_num = 5
	for p in range(2):
		var pl = g.players[p]
		pl["hand"] = []
		pl["gems"] = 6
		pl["mana"] = 6
		pl["spell_mana"] = 1
		pl["attack_token"] = p == 0
		for id in FILLER:
			g.summon(p, id)
		g.events.clear()
	g.priority = 0
	return g

func _initialize():
	var args = OS.get_cmdline_user_args()
	var ai = load("res://src/ai/ai_player.gd")
	var only = []
	for a in args:
		if a.begins_with("ai="):
			ai = load(a.substr(3))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
	var db = CardDB.new()
	db.load_pack("res://content/base")
	load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db)
	var seen = {}
	var low = 0
	for champ in Versus.new_champion_ids(db):
		if not only.is_empty() and not (only.has(champ) or only.has(champ.get_slice(":", 1))):
			continue
		for id in db.deck_list(db.champions[champ]["starter_deck"]):
			if seen.has(id):
				continue
			seen[id] = true
			var g = board(db)
			g.players[0]["hand"] = [id]
			var bot = ai.new("auto", "normal")
			bot._prepare(g, 0)
			var best = null
			for a in bot._play_actions(g, 0):
				var s = bot._score_action(g, 0, g.card(id), a)
				best = s if best == null else max(best, s)
			if best == null:
				continue
			if best <= 0.0:
				low += 1
			if best <= 0.0 or args.has("all"):
				var info = g.card(id)
				print("%6.2f  %-36s %s" % [best, id, str(info.get("text", "")).substr(0, 110)])
	print("cards scored 0 or less: %d of %d" % [low, seen.size()])
	quit()
