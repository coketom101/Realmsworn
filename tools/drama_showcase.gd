extends "res://tools/play_showcase.gd"
# Dev tool: a short film of the battle drama effects (src/ui/drama): deaths by what killed them, units that react,
# scars on the table and the champions' final blows. Film it as tools/play_showcase.gd says:
#   ... -s tools/drama_showcase.gd -- acts=die:frostmere,fight,big,finish:base:champ_veyra [phone] [drama=full|light|off]
# acts: land:<region> its weather, calm and then as a storm; turn: the lead changes hands twice (the board's light); ult: your
# Ultimate; die:<region> three enemies burned by that region's element (the first by a frozen, cursed look for "frozen",
# "curse"); fight: an attack with blocks, a kill and a heavy hit; low: one of yours hurt badly, then healed;
# chain: seven hits in one go, the last ones on the Nexus (src/ui/combo_finish.gd; chain:foe the enemy's, chain:kill one that
# fells three, chain:end one that wins the battle);
# chest: a boss's treasure cracked open, its legendary choices and the gold it pays; finish:<champion id> that champion's last blow; every other act is one of play_showcase's cards.
const Effects = preload("res://src/engine/effects.gd")
var acting = ""
var drama = "full"

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("drama="):
			drama = a.substr(6)
	super()

func _start():
	ui.profile["settings"]["battle_drama"] = drama
	super()

func _own(act: String) -> bool:
	return act.begins_with("land:") or act.begins_with("chain") or act in ["turn", "ult", "partners", "hurt"] or act.begins_with("die:") or act.begins_with("finish:") or act in ["fight", "low", "nexus", "chest"]

func _act(id):
	if not _own(id):
		return super(id)
	acting = id
	ready_card = id
	if id == "chest":
		return
	var g = ui.game
	if id.begins_with("land:") or id == "ult":
		if id != "ult":
			ui._land = {"battle": ui.battle_serial, "region": id.substr(5).replace("_", " ")}
		for p in range(2):
			g.players[p]["nexus"] = int(g.players[p]["max_nexus"])
		ui.fx_before = {}
		ui._refresh()
		return
	ui.fx_before = {}
	if g.phase == "over" or id.begins_with("finish:"):
		ui.screenshot_setup("combat")
		g = ui.game
	g.phase = "main"
	for p in range(2):
		g.players[p]["board"].clear()
		g.players[p]["hand"] = []
		g.players[p]["mana"] = 10
	var foes = ["base:troll", "base:gorebull", "base:troll"]
	var mine = ["base:recruit", "base:gorebull", "base:moth"]
	if id.begins_with("die:"):
		var card = _card_of(id.substr(4))
		mine = ["base:recruit", card, "base:moth"]
		foes = ["base:troll", "base:gorebull", "base:moth", "base:troll"]
	elif id.begins_with("finish:"):
		var champ = str(ui.db.champions[id.substr(7)]["card"]) if ui.db.champions.has(id.substr(7)) else id.substr(7)
		mine = ["base:recruit", champ, "base:moth"]
		foes = []
		_lead(champ)
		g.players[1]["nexus"] = 2
	for c in mine:
		g.summon(0, c)
	for c in foes:
		g.summon(1, c)
	g._resolve_events()
	if id == "fight":
		for u in g.players[0]["board"]:
			u["power_bonus"] = int(u.get("power_bonus", 0)) + 8
			u["health_bonus"] = int(u.get("health_bonus", 0)) + 6
	g.priority = 0
	g.players[0]["attack_token"] = true
	ui._refresh()

# A unit of this region, else any.
func _card_of(region: String) -> String:
	for id in ui.db.cards:
		var c = ui.db.cards[id]
		if str(c.get("region", "")).to_lower() == region and c.get("type", "") == "unit" and not c.get("champion", false):
			return id
	return "base:recruit"

func _play():
	if acting == "":
		return super()
	var id = acting
	acting = ""
	ready_card = ""
	if id == "chest":
		_chest()
		return
	var g = ui.game
	var me = g.players[0]["board"]
	var foe = g.players[1]["board"]
	if id.begins_with("land:"):
		g.players[1]["nexus"] = 3
		ui._refresh()
		return
	if id == "partners":   # a hand of cards that work together; one is picked up
		g.players[0]["mana"] = 10
		g.players[0]["hand"] = ["base:veyra", "base:veincut_initiate", "base:siphon", "base:hall_of_scars", "base:crimson_tidecaller", "base:open_vein"]
		ui._refresh()
		ui.get_tree().create_timer(1.2).timeout.connect(func(): ui.BattleFx.LivingHand.glow(ui, 0))
		return
	if id == "hurt":       # both heroes take blows, one after the other
		Effects.run_list(g, [{"op": "damage", "target": "own_nexus", "amount": 9}], {"player": 0, "source": me[1]["uid"]}, 1)
		g._resolve_events()
		ui._refresh()
		return
	if id.begins_with("chain"):
		var by = 1 if id == "chain:foe" else 0
		for i in range(7):
			var what = [{"op": "damage", "target": "all_enemies", "amount": 2}] if id == "chain:kill" or i in [1, 3] else []
			if id != "chain:kill" or i > 2:
				what.append({"op": "damage", "target": "enemy_nexus", "amount": 9 if id == "chain:end" and i > 4 else 2})
			Effects.run_list(g, what, {"player": by, "source": g.players[by]["board"][i % 3]["uid"]}, 1)
		g._resolve_events()
		g._check_winner()
		ui._refresh()
		return
	if id == "turn":
		Effects.run_list(g, [{"op": "damage", "target": "enemy_nexus", "amount": 14}, {"op": "damage", "target": "all_enemies", "amount": 9}], {"player": 0, "source": me[1]["uid"]}, 1)
		g._resolve_events()
		ui._refresh()
		return
	if id == "ult":
		g.players[0]["ult"] = {"name": "Showcase", "text": "Deal 2 to all enemies.", "need": 1, "points": 1, "used": false, "charge": {}, "how": "", "effects": [{"op": "damage", "target": "all_enemies", "amount": 2}], "card": ""}
		todo = [{"type": "ultimate", "player": 0}]
		return
	if id == "die:frozen" or id == "die:curse":
		for u in [foe[1], foe[3]] if id == "die:curse" else [foe[1], foe[2]]:
			if id == "die:frozen":
				u["frozen"] = true
			Effects.run_list(g, [{"op": "kill" if id == "die:curse" else "damage", "target": "event_unit", "amount": 40}], {"player": 0, "source": me[1]["uid"], "event_unit": u["uid"]}, 1)
	elif id.begins_with("die:"):
		Effects.run_list(g, [{"op": "damage", "target": "all_enemies", "amount": 7}], {"player": 0, "source": me[1]["uid"]}, 1)
	elif id == "low":
		me[1]["damage"] = max(0, g.health_of(me[1]) - 1)
	elif id == "nexus":
		Effects.run_list(g, [{"op": "damage", "target": "enemy_nexus", "amount": 12}], {"player": 0, "source": me[1]["uid"]}, 1)
	else:
		_fight(g, me, foe, id == "fight")
		return
	g._resolve_events()
	ui._refresh()

func _fight(g, me, foe, blocks):
	var group = []
	var pairs = {}
	for i in range(me.size()):
		group.append({"attacker": me[i]["uid"]})
		if blocks and i < foe.size():
			pairs[me[i]["uid"]] = foe[i]["uid"]
	todo = [{"type": "attack", "player": 0, "attackers": group}, {"type": "block", "player": 1, "blocks": pairs}, {"type": "pass"}, {"type": "pass"}]

# One move at a time, each once the board has been laid out and the last one's effects are over.
var todo = []
var todo_at = 0
func _process(delta):
	if todo.is_empty() or timing:
		return super(delta)
	frame += 1
	var chest = ui.screen_root.find_child("RewardChest", true, false)
	if chest != null and todo_at > frame and frame == todo_at - 30:
		chest._press(true)
	if frame < todo_at:
		return false
	var a = todo.pop_front()
	if a["type"] == "wait":   # the chest has been held; then its rewards are looked at
		todo_at = frame + 110
		next_at = todo_at + 5
		return false
	var g = ui.game
	if a["type"] == "pass":
		if g.phase == "over" or g.attacks.is_empty():
			todo = []
			return false
		a["player"] = g.priority
	ui._do(a)
	todo_at = frame + int(ui.fx_left() * 30.0) + 5
	next_at = todo_at + GAP
	return false

func _chest():
	ui.chest_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
	ui.show_run()
	var stop = ""
	for n in ui.run.adventure()["nodes"]:
		if n["type"] == "boss":
			stop = n["id"]
			break
	ui.run.state["node"] = stop
	ui.run.state["status"] = "reward"
	ui.run.state["gold"] = int(ui.run.state["gold"]) + 120
	var ids = {}
	for id in ui.db.powers:
		var r = str(ui.db.powers[id].get("rarity", ""))
		if ui.db.powers[id].get("universal", false) and not ids.has(r) and r in ["rare", "epic", "legendary"]:
			ids[r] = id
	ui.run.state["offer"] = {"kind": "power", "options": [ids["rare"], ids["legendary"], ids["epic"]], "gold_won": 120}
	ui.show_run()
	todo = [{"type": "wait"}, {"type": "wait"}]
	todo_at = frame + 48
