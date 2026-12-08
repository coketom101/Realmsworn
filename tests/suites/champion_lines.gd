extends "res://tests/suite.gd"
# Champions that talk (src/content/champion_lines.gd + main._hero_speech): your champion says a line in a speech
# bubble when its card is played and when it levels up.
const ChampionLines = preload("res://src/content/champion_lines.gd")

func test_every_bundled_champion_has_lines():
	var missing = []
	for cid in db.champions:
		var card = str(db.champions[cid].get("card", ""))
		if ChampionLines.line(db, card, "play") == "" or ChampionLines.line(db, card, "level") == "":
			missing.append(cid)
	check(missing.is_empty(), "every bundled champion has a play and a level-up line: %s" % str(missing.slice(0, 5)))
	var card = str(db.champions["base:champ_veyra"]["card"])
	var forms = CardDB.level_forms(db.cards[card])
	check(not forms.is_empty() and ChampionLines.entry(db, forms[0]) == ChampionLines.entry(db, card), "a levelled form finds its champion's lines")
	check(ChampionLines.entry(db, "base:recruit").is_empty(), "a card that is no champion has none")
	completed = true

func _bubble(ui):
	var found = ui.screen_root.find_children("HeroBubble*", "", true, false)
	return found[-1] if not found.is_empty() else null

func test_your_champion_speaks_when_played_and_levelled():
	var ui = make_ui(83)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 7)
	var id = ""
	for o in ui.run.available_nodes():
		ui.run.enter(o)
		if ui.run.state["status"] == "reward":
			ui.run.choose_reward(0)
		break
	for o in ui.run.available_nodes():
		if ui.run.node(o)["type"] in ["encounter", "elite"]:
			id = o
	check(id != "", "a battle stop on the road")
	if id == "":
		ui.free()
		completed = true
		return
	ui.run.enter(id)
	ui.start_run_battle()
	ui._refresh()
	check(_bubble(ui) == null, "nothing said before a champion is played")
	var card = str(db.champions["base:champ_veyra"]["card"])
	ui.game.fx.append({"t": "play", "p": 1, "card": card, "type": "unit"})
	ui._refresh()
	check(_bubble(ui) == null, "the enemy playing a champion does not make yours speak")
	ui.game.fx.append({"t": "play", "p": 0, "card": card, "type": "unit"})
	ui._refresh()
	var b = _bubble(ui)
	check(b != null and b.text == ChampionLines.line(db, card, "play"), "playing your champion: its play line")
	check(b != null and b.speaker == "Veyra", "under its own name")
	var into = CardDB.level_forms(db.cards[card])[0]
	ui.game.fx.append({"t": "level_up", "p": 0, "uid": 1, "card": into, "from": card})
	ui._refresh()
	b = _bubble(ui)
	check(b != null and b.text == ChampionLines.line(db, into, "level"), "levelling up: its level-up line")
	if not ui.profile.has("settings"):
		ui.profile["settings"] = {}
	ui.profile["settings"]["speech_bubbles"] = false
	ui.hero_bubble = {}
	ui.game.fx.append({"t": "play", "p": 0, "card": card, "type": "unit"})
	ui._refresh()
	check(ui.hero_bubble.is_empty(), "Speech bubbles off: quiet")
	ui.profile["settings"].erase("speech_bubbles")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
