extends "res://tests/suite.gd"
# Written banter and boss taunts (2026-12-24, Thomas): champions who meet on the table talk to each other, your
# champion answers a boss, and bosses taunt you and remember how your last battle ended (src/content/banter.gd,
# boss_lines.gd, src/ui/battle_talk.gd).
const Banter = preload("res://src/content/banter.gd")
const BossLines = preload("res://src/content/boss_lines.gd")
const Bubble = preload("res://src/ui/speech_bubble.gd")
const VEYRA = "base:champ_veyra"
const GRASK = "base:champ_grask"   # knows Veyra: words of their own as friends and as enemies
const Talk = preload("res://src/ui/battle_talk.gd")

func _card(id) -> String:
	return str(db.champions[id]["card"])

func test_every_champion_has_something_to_say():
	var missing = []
	for id in db.champions:
		var w = Banter.words(id)
		if w.is_empty() or ["call", "hail", "answer", "challenge"].any(func(k): return str(w.get(k, "")) == "") or w.get("retort", []).size() != 2:
			missing.append(id)
		elif Banter.champion_of(db, _card(id)) != id:
			missing.append(id + " (card)")
	check(missing.is_empty(), "every champion has banter, found from its card: %s" % str(missing.slice(0, 5)))
	completed = true

func test_who_talks_to_whom():
	var said = {}
	var friends = Banter.on_arrival(VEYRA, 0, [GRASK], [], said)
	check(friends["lines"].size() == 2 and friends["lines"].all(func(l): return l["side"] == 0), "two of yours who know each other talk on your side")
	check(friends["keys"][0].begins_with("bond:"), "with words of their own")
	var enemies = Banter.on_arrival(VEYRA, 0, [], [GRASK], said)
	check(enemies["lines"][0]["side"] != enemies["lines"][1]["side"], "enemies talk across the table")
	check(enemies["lines"][0]["text"] != friends["lines"][0]["text"], "and not as they do when they are friends")
	Banter.note(said, friends)
	var again = Banter.on_arrival(VEYRA, 0, [GRASK], [], said)
	check(again["keys"][0].begins_with("hail:") and again["lines"][0]["who"] == GRASK, "their words are used up: the one who was there hails the newcomer")
	Banter.note(said, again)
	Banter.note(said, Banter.on_arrival(VEYRA, 0, [GRASK], [], said))
	check(Banter.on_arrival(VEYRA, 0, [GRASK], [], said).is_empty(), "and then they have nothing new to say")
	var stranger = Banter.on_arrival(VEYRA, 0, [], ["base:champ_tamsin"], {})
	check(stranger["lines"][0]["who"] == VEYRA and stranger["lines"][1]["who"] == "base:champ_tamsin", "strangers: the newcomer challenges, the other answers")
	var twin = Banter.on_arrival(VEYRA, 0, [], [VEYRA], {})
	check(twin["keys"] == ["mirror:" + VEYRA], "the same champion on both sides notices")
	for id in db.champions:   # nobody's words are left with a gap in them
		for l in Banter.on_arrival(id, 0, [VEYRA], [], {}).get("lines", []) + Banter.on_arrival(VEYRA, 0, [id], [], {}).get("lines", []):
			if str(l["text"]).contains("{"):
				check(false, "%s says a line with a gap: %s" % [id, l["text"]])
	completed = true

func test_retorts_run_out_except_before_the_last_boss():
	var said = {}
	var a = Banter.retort(VEYRA, said)
	said[a["key"]] = true
	var b = Banter.retort(VEYRA, said)
	said[b["key"]] = true
	check(a["text"] != b["text"] and Banter.retort(VEYRA, said).is_empty(), "two answers, each once")
	check(Banter.retort(VEYRA, said, true)["text"] == Banter.words(VEYRA)["challenge"], "the boss that ends the road gets the challenge")
	said["challenge:" + VEYRA] = true
	check(not Banter.retort(VEYRA, said, true).is_empty(), "and never silence")
	completed = true

func test_a_boss_remembers():
	var profile = {}
	check(BossLines.greeting(profile, "The Rime Matron") == "intro", "a boss you never met says its own line")
	BossLines.remember(profile, "The Rime Matron, Awake", false)
	check(BossLines.greeting(profile, "The Rime Matron") == "back", "after beating you it knows you are back")
	BossLines.remember(profile, "The Rime Matron", true)
	check(BossLines.greeting(profile, "The Rime Matron") == "beaten", "after losing to you it knows that too")
	BossLines.remember(profile, "The Rime Matron", true)
	check(BossLines.greeting(profile, "The Rime Matron") == "intro", "but not every time")
	for m in ["back", "beaten"] + BossLines.TAUNTS:
		var line = BossLines.taunt("The Rime Matron", "Frostmere", m, "Veyra", 1)
		check(line != "" and not line.contains("{"), "a line for %s: %s" % [m, line])
	completed = true

# The first boss of the Ashen Road with Veyra, the opening hand kept.
func _boss_battle(ui) -> Dictionary:
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", VEYRA, 5)
	for n in ui.run.adventure()["nodes"]:
		if n["type"] != "boss":
			continue
		for m in ui.run.adventure()["nodes"]:
			if (m.get("next", []) as Array).has(n["id"]) and not ui.run.is_hidden(m):
				ui.run.state["position"] = m["id"]
				ui.run.state["status"] = "map"
				ui.run.state["offer"] = {}
				ui.run.enter(n["id"])
				ui.start_run_battle()
				for p in range(2):
					if ui.game.phase == "mulligan":
						ui.game.apply({"type": "mulligan", "player": p, "indices": []})
				return n
	return {}

func _quiet_down(ui):
	ui.boss_bubble = {}
	ui.hero_bubble = {}

func test_your_champion_answers_the_boss():
	var ui = make_ui(91)
	var n = _boss_battle(ui)
	ui._refresh()
	check(not ui.boss_bubble.is_empty() and not ui.hero_bubble.is_empty(), "the boss opens and Veyra answers")
	check(Banter.words(VEYRA)["retort"].has(ui.hero_bubble.get("text", "")) or Banter.words(VEYRA)["challenge"] == ui.hero_bubble.get("text", ""), "in her own words")
	check(int(ui.hero_bubble.get("from", 0)) > int(ui.boss_bubble["from"]), "after it has spoken")
	check(ui.run.state["banter"].size() == 1 and not JSON.stringify(ui.run.state["banter"]).is_empty(), "the run remembers what was said")
	ui.game.phase = "over"
	ui.game.winner = 1
	ui._on_battle_done()
	check(BossLines.greeting(ui.profile, str(n["name"])) == "back", "the lost battle is remembered")
	ui.free()
	completed = true

func test_taunts_in_the_fight():
	var ui = make_ui(92)
	_boss_battle(ui)
	ui._refresh()
	_quiet_down(ui)
	var g = ui.game
	g.players[0]["nexus"] -= int(ceil(g.players[0]["max_nexus"] * 0.1))
	ui._refresh()
	check(ui.boss_bubble.is_empty(), "a small wound is not worth a word")
	g.players[0]["nexus"] -= int(ceil(g.players[0]["max_nexus"] * 0.2))
	ui._refresh()
	check(ui.boss_said.has("hit") and not ui.boss_bubble.is_empty(), "a big one is")
	_quiet_down(ui)
	var hero = g.summon(0, _card(VEYRA))
	ui._refresh()
	g.players[0]["board"].erase(hero)
	ui._refresh()
	check(not ui.boss_said.has("fell"), "one taunt a round")
	g.round_num += 1
	hero = g.summon(0, _card(VEYRA))
	ui._refresh()
	g.players[0]["board"].erase(hero)
	g.fx.append({"t": "gone", "uid": hero["uid"], "how": "recall"})
	ui._refresh()
	check(not ui.boss_said.has("fell"), "a champion called back has not fallen")
	hero = g.summon(0, _card(VEYRA))
	ui._refresh()
	g.players[0]["board"].erase(hero)
	ui._refresh()
	check(ui.boss_said.has("fell") and not str(ui.boss_bubble.get("text", "{")).contains("{"), "one that fell has: %s" % str(ui.boss_bubble.get("text", "")))
	_quiet_down(ui)
	g.round_num += 1
	g.fx.append({"t": "guard_break", "p": 1})
	ui._refresh()
	check(ui.boss_said.has("guard") and not ui.boss_bubble.is_empty(), "its guard breaking hurts its pride")
	ui.free()
	completed = true

func test_champions_talk_on_the_table():
	var ui = make_ui(93)
	_boss_battle(ui)
	ui._refresh()
	_quiet_down(ui)
	var g = ui.game
	g.summon(1, _card(GRASK))
	g.summon(0, _card(VEYRA))
	g.fx.append({"t": "play", "p": 0, "card": _card(VEYRA), "type": "unit"})
	ui._refresh()
	check(ui.boss_bubble.get("who", "") == db.cards[_card(GRASK)]["name"] and ui.hero_bubble.get("who", "") == db.cards[_card(VEYRA)]["name"], "Veyra meets Grask: both speak, each from its own side")
	var shown = ui.screen_root.find_children("*Bubble*", "Control", true, false).filter(func(b): return b is Bubble and not b.is_queued_for_deletion())
	check(shown.size() >= 2 and shown.any(func(b): return b.wait > 0.0), "both bubbles are on the page, the answer opening a little later")
	# while they talk nobody starts something new, and a level-up cuts it short
	var words = str(ui.hero_bubble["text"])
	g.fx.append({"t": "play", "p": 1, "card": _card(GRASK), "type": "unit"})
	ui._refresh()
	check(str(ui.hero_bubble["text"]) == words, "no new talk over the old one")
	_quiet_down(ui)
	g.players[1]["board"].clear()
	g.summon(0, _card(GRASK))
	g.fx.append({"t": "play", "p": 0, "card": _card(GRASK), "type": "unit"})
	ui._refresh()
	check(ui.boss_bubble.is_empty() and not ui.hero_bubble.get("next", {}).is_empty(), "two of yours talk one after the other from your Nexus")
	check(int(ui.hero_bubble["next"]["from"]) >= int(ui.hero_bubble["until"]), "never both at once in the same place")
	ui.free()
	completed = true

func test_quiet_when_switched_off():
	var ui = make_ui(94)
	var old = ui.profile.get("settings", {}).duplicate()
	ui.profile["settings"]["speech_bubbles"] = false
	_boss_battle(ui)
	ui._refresh()
	var g = ui.game
	g.summon(1, _card(GRASK))
	g.fx.append({"t": "play", "p": 0, "card": _card(VEYRA), "type": "unit"})
	g.players[0]["nexus"] = 1
	ui._refresh()
	check(ui.boss_bubble.is_empty() and ui.hero_bubble.is_empty(), "the Speech bubbles setting silences everything")
	ui.profile["settings"] = old
	ui.free()
	completed = true

func test_bubbles_keep_to_their_side():
	var box = Vector2(200, 40)
	check(Bubble.clear_y(0, 100, box, [Rect2(0, 0, 400, 300)], 600, 250) >= 300.0, "a bubble steps past what is in its way")
	check(Bubble.clear_y(0, 100, box, [Rect2(0, 200, 400, 400)], 600, 250) >= 254.0, "and never over to the other side of the table, even when there is no free place")
	check(Talk._read_time("Hm.") >= 2000, "a short answer still stands long enough to read")
	completed = true
