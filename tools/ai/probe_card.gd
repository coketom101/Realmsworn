extends SceneTree
# Shows how the AI scores one card on a board you describe, effect by effect, to find blind spots fast.
# godot --headless --path . -s tools/ai/probe_card.gd -- card=<id> [allies=a,b] [enemies=c,d] [hand=x,y]
#   [deck=x,y] [equip=<ally index>:<equipment id>] [stacks=<ally index>:<keyword>:<n>] [mana=6] [token=0|1]
#   [ai=<script>]
# Ids may leave out "base:"; the board starts at round 5 with the card in hand (plus hand=).
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")

func _id(db, s):
	if db.cards.has(s):
		return s
	for k in db.cards:
		if k.get_slice(":", 1) == s:
			return k
	return s

func _list(db, s):
	var out = []
	for part in s.split(","):
		if part != "":
			out.append(_id(db, part))
	return out

func _initialize():
	var args = OS.get_cmdline_user_args()
	var opts = {"allies": "", "enemies": "recruit,recruit", "hand": "", "deck": "", "mana": "6", "token": "1"}
	var equips = []
	var stacks = []
	var ai = load("res://src/ai/ai_player.gd")
	for a in args:
		var k = a.get_slice("=", 0)
		var v = a.substr(k.length() + 1)
		if k == "equip":
			equips.append(v)
		elif k == "stacks":
			stacks.append(v)
		elif k == "ai":
			ai = load(v)
		else:
			opts[k] = v
	var db = CardDB.new()
	db.load_pack("res://content/base")
	load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db)
	var card = _id(db, opts.get("card", ""))
	var g = Combat.new(db, 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var deck = _list(db, opts["deck"])
	g.setup({"player": {"cards": deck + filler.slice(deck.size())}, "enemy": {"cards": filler}, "rules": Combat.RULES})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	g.round_num = 5
	for p in range(2):
		var pl = g.players[p]
		pl["hand"] = []
		pl["gems"] = int(opts["mana"])
		pl["mana"] = int(opts["mana"])
		pl["spell_mana"] = 1
		pl["attack_token"] = (p == 0) == (opts["token"] == "1")
	for id in _list(db, opts["allies"]):
		g.summon(0, id)
	for id in _list(db, opts["enemies"]):
		g.summon(1, id)
	for e in equips:
		var u = g.find_unit(g.board_ids(0)[int(e.get_slice(":", 0))])
		u["equip"] = _id(db, e.substr(e.find(":") + 1))
	for s in stacks:
		var parts = s.split(":")
		var u2 = g.find_unit(g.board_ids(0)[int(parts[0])])
		g.add_stacks(u2, _id(db, parts[1] + ":" + parts[2]) if parts.size() > 3 else parts[1], int(parts[-1]))
	g.events.clear()
	g.priority = 0
	g.players[0]["hand"] = [card] + _list(db, opts["hand"])
	var bot = ai.new("auto", "normal")
	bot._prepare(g, 0)
	print("card %s: %s" % [card, g.card(card).get("text", "")])
	for id in g.board_ids(0):
		var u = g.find_unit(id)
		print("  ally %d %s %d|%d %s eq=%s" % [id, u["card"], g.power_of(u), g.health_of(u), str(g.keywords_of(u)), u["equip"]])
	var info = g.card(card)
	for a in bot._play_actions(g, 0):
		if a.get("index", -1) != 0:
			continue
		var s = bot._score_action(g, 0, info, a)
		print("action target=%s targets=%s -> %.2f" % [str(a.get("target", null)), str(a.get("targets", [])), s])
		for e in info.get("effects", []):
			print("    %-18s %.2f" % [e.get("op", ""), bot._score_effect(g, 0, e, a.get("target", -1), 0, -1)])
	print("pass/evaluate now: %.2f" % bot.evaluate(g, 0))
	quit()
