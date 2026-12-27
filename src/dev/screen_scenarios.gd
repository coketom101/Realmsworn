extends RefCounted
# Dev-tool scenarios: named UI states for tools/screenshot.gd and the shot/check tools, and the scripted moves
# that tools/anim_frames.gd and the recording tools animate. Moved out of src/ui/main.gd (refactor, 2026-12-11) so
# the game itself never parses them: main.screenshot_setup() and main.fx_demo_step() load this file on first use
# and forward here. `ui` is the running main.gd; main's constants and preloads are read as Main.<NAME>.
const Heroics = preload("res://src/engine/heroics.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const TurnTide = preload("res://src/engine/turn_tide.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const Giants = preload("res://src/adventure/giants.gd")
const GiantUI = preload("res://src/ui/giant_ui.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")
const Monster = preload("res://src/engine/monster.gd")
const GildedBook = preload("res://src/progression/gilded_book.gd")
const Main = preload("res://src/ui/main.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")

var ui

func _init(host):
	ui = host

# Dev tool hook for tools/anim_frames.gd: the moves that the "fx_combat" scenario animates, one per call.
func fx_demo_step(n):
	var pace = ui.playback_speed()
	ui.profile["settings"]["enemy_pace"] = "instant"
	match n:
		65:   # your last card is drawn and the deck fills up again (deck_top_up scenario): both sides pass the round away
			var g = ui.game
			g.players[ui.ME]["deck"] = g.players[ui.ME]["deck"].slice(0, 1)
			ui.fx_before = Main.BattleFx.snapshot(g)
			var was = g.round_num
			for i in range(6):
				if g.round_num != was:
					break
				ui._do({"type": "pass", "player": g.priority})
		60, 61:   # a mission moves (mission_<kind> scenarios): 60 the enemy attacks (or your attack on the gate), 61 its last step
			var g = ui.game
			var side = ui.FOE if g.mission["kind"] == "escort" and n == 60 else ui.ME
			for u in g.players[1 - side]["board"].duplicate():
				g.obliterate(u)
			while g.players[side]["board"].size() < 2:
				g.summon(side, "base:recruit")
			if n == 61:
				g.mission["count"] = int(g.mission["goal"]) - 2
			g.fx.clear()
			ui.fx_seen = 0
			g.phase = "main"
			g.attacks = []
			g.players[side]["attack_token"] = true
			g.priority = side
			ui.fx_before = Main.BattleFx.snapshot(g)
			ui._do({"type": "attack", "player": side, "attackers": g.players[side]["board"].map(func(u): return {"attacker": u["uid"]})})
			if g.phase == "block":
				ui._do({"type": "block", "player": 1 - side, "blocks": {}})
			while g.phase == "combat_response":
				ui._do({"type": "pass", "player": g.priority})
		50:   # your Ultimate (heroics_ready scenario), or the pair's (team_ready)
			var with = Main.Combat.TeamUlt.ready(ui.game, ui.ME)
			ui._do({"type": "ultimate", "player": ui.ME} if with.is_empty() else {"type": "ultimate", "player": ui.ME, "with": with[0]})
		51:   # the card that makes a chain of three
			for a in ui.game.legal_actions(ui.ME):
				if a["type"] == "play":
					ui.game.players[ui.ME]["counters"]["cards_played_round"] = 2
					ui._do(a)
					break
		62:   # the blow that starts a last stand ("last_stand_falls")
			land_fatal_blow()
			ui._refresh()
		63:   # ... and the attack that wins it: nobody blocks, and it is just enough (boss_falls: that beats the final boss)
			ui.ai_enabled = false
			ui.game.players[ui.FOE]["nexus"] = 12
			ui._do({"type": "attack", "player": ui.ME, "attackers": ui.game.board_ids(ui.ME).map(func(uid): return {"attacker": uid})})
			for i in range(4):
				if ui.game.phase == "block":
					ui._do({"type": "block", "player": ui.game.priority, "blocks": []})
				elif ui.game.phase == "combat_response":
					ui._do({"type": "pass", "player": ui.game.priority})
		64:   # the attack that does a comeback goal ("tide_goal"): two of theirs block and fall
			var mine = ui.game.board_ids(ui.ME)
			var theirs = ui.game.board_ids(ui.FOE)
			ui.game.apply({"type": "attack", "player": ui.ME, "attackers": mine.map(func(uid): return {"attacker": uid})})
			for i in range(4):
				if ui.game.phase == "block":
					ui.game.apply({"type": "block", "player": ui.game.priority, "blocks": {mine[1]: theirs[0], mine[2]: theirs[1]}})
				elif ui.game.phase == "combat_response":
					ui.game.apply({"type": "pass", "player": ui.game.priority})
			ui.game.priority = ui.ME
			ui._refresh()
		52:   # taking aim at a giant's last part (giant_breaks and giant_fall scenarios)
			GiantUI.press(ui, 2)
		53:   # your whole table swings at it
			ui._on_select_all()
			ui._on_attack()
		54:   # and the fight begins
			ui._do({"type": "pass", "player": ui.ME})
		55:   # your next fight is with the wild monster (monster_* scenarios)
			MonsterUI.Kit.press(ui)
		56:   # a Round Start: it arrives, or attacks both sides
			ui.game.round_num += 1
			Monster.round_start(ui.game)
			ui.game._check_deaths()
			ui.game._resolve_events()
			ui._refresh()
		57:   # its last health
			ui.game.monster["hp"] = 2
			ui._refresh()
		30:   # the boss crosses into its second phase (boss_phase scenarios, tools/anim_frames.gd boss/boss_late)
			ui.game.players[ui.FOE]["nexus"] = ui.game.players[ui.FOE]["max_nexus"] / 2 + 1
			ui.game.damage_nexus(ui.FOE, 2)
			ui.game._resolve_events()
			ui._refresh()
		1:
			ui._do({"type": "pass", "player": ui.ME})
		2:
			ui.game.players[ui.ME]["hand"] = ["base:spark"]
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			var foe = ui.game.players[ui.FOE]["board"]
			ui._do({"type": "play", "player": ui.ME, "index": 0, "target": foe[-1]["uid"] if not foe.is_empty() else -1})
		3:
			ui.game.players[ui.ME]["hand"] = ["base:moth"]
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			ui._do({"type": "play", "player": ui.ME, "index": 0})
		4, 5:
			# "fx_level_up": Corvin's path finishes on its own (4: flip); Kael's two paths ask for a choice (5)
			if n == 4:
				ui.game.players[ui.ME]["counters"]["enemies_died"] = 4
			else:
				for u in ui.game.players[ui.ME]["board"]:
					if u["card"] == "base:kael":
						u["kills"] = 2
			ui.game.players[ui.ME]["hand"] = ["base:moth"]
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			ui._do({"type": "play", "player": ui.ME, "index": 0})
		6:
			ui._do({"type": "choose", "player": ui.ME, "index": 1})
		7, 8, 9:
			# "fx_juice": a buff, a keyword and Frostbite, each flying from its card to its target
			var mine = ui.game.players[ui.ME]["board"]
			var foe = ui.game.players[ui.FOE]["board"]
			var plays = {7: ["base:tempering_call", mine[0]["uid"] if not mine.is_empty() else -1],
				8: ["base:ward", mine[1]["uid"] if mine.size() > 1 else -1], 9: ["base:chill", foe[-1]["uid"] if not foe.is_empty() else -1]}
			ui.game.players[ui.ME]["hand"] = [plays[n][0]]
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			ui._do({"type": "play", "player": ui.ME, "index": 0, "target": plays[n][1]})
		10:
			# everyone attacks; both blockers fall and the last blow ends the battle
			var mine = ui.game.players[ui.ME]["board"]
			var foe = ui.game.players[ui.FOE]["board"]
			ui.game.priority = ui.ME
			ui.game.attacking_player = -1
			ui.game.players[ui.ME]["attack_token"] = true
			var atk = []
			for u in mine:
				atk.append({"attacker": u["uid"]})
			ui.game.apply({"type": "attack", "player": ui.ME, "attackers": atk})
			var blk = {}
			for i in range(min(foe.size(), mine.size() - 1)):
				blk[mine[i]["uid"]] = foe[i]["uid"]
			ui.game.apply({"type": "block", "player": ui.FOE, "blocks": blk})
			ui._refresh()
		11:
			ui._do({"type": "pass", "player": ui.ME})
		12, 14:
			# "fx_juice" + volley: a Volley spell (12; the blades fly once both sides pass, 13), then a spell that
			# burns every enemy (14: a bolt to each)
			ui.game.players[ui.ME]["hand"] = ["base:storm_of_edges" if n == 12 else "base:static_burst"]
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			ui.game.players[ui.FOE]["nexus"] = 20
			if not ui.fx_before.is_empty():
				ui.fx_before["nexus"][ui.FOE] = 20   # the demo's Nexus top-up is not damage or healing
			ui.game.round_num = max(1, ui.game.round_num)   # a Volley before round 1 makes no attack
			ui._do({"type": "play", "player": ui.ME, "index": 0})
			if not ui.game.stack.is_empty() and ui.game.priority == ui.FOE:
				ui._do({"type": "pass", "player": ui.FOE})
		15, 16, 17, 27:
			# "fx_juice" + effects: one of your units recalls an enemy (15), burns three cards off the enemy deck and
			# makes the enemy discard (16), then seizes an enemy and inverts another (17) (dev demo: runs the effects);
			# "fx_juice" + ability: a unit's ability hits the enemy Nexus and an enemy unit (27)
			var mine = ui.game.players[ui.ME]["board"]
			var foe = ui.game.players[ui.FOE]["board"]
			if mine.is_empty() or foe.is_empty():
				return
			var lists = {15: [{"op": "recall", "target": "chosen"}],
				16: [{"op": "mill", "amount": 3, "side": "enemy"}, {"op": "discard", "amount": 1, "side": "enemy"}],
				17: [{"op": "steal_unit", "target": "chosen"}, {"op": "swap_stats", "target": "all_enemies"}],
				27: [{"op": "damage", "amount": 3, "target": "enemy_nexus"}, {"op": "damage", "amount": 1, "target": "chosen"}]}
			load("res://src/engine/effects.gd").run_list(ui.game, lists[n], {"player": ui.ME, "source": mine[0]["uid"], "target": foe[0]["uid"]}, 1)
			ui.game._resolve_events()
			ui._refresh()
		28, 29:
			# "fx_juice" + keywords: you play a unit whose When summoned steals a card (28: its keywords flare as it
			# lands, the steal flares on it, the card flies over), then one that deals damage (29)
			ui.game.players[ui.FOE]["hand"] = ["base:troll", "base:spark"] + ui.game.players[ui.FOE]["hand"].slice(0, 2)
			ui.game.players[ui.ME]["hand"] = ["base:wavebreaker_corsair" if n == 28 else "base:cinder_ram"]
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			var foe = ui.game.players[ui.FOE]["board"]
			ui._do({"type": "play", "player": ui.ME, "index": 0, "target": foe[0]["uid"] if not foe.is_empty() else -1})
		30:
			# "fx_juice" + keywords: a keyword gained, a keyword taken away, three keywords' own abilities going off
			# and the enemy's hand taxed (dev demo: runs the effects and reports the keyword pops directly)
			var mine = ui.game.players[ui.ME]["board"]
			var foe = ui.game.players[ui.FOE]["board"]
			if mine.size() < 2 or foe.is_empty():
				return
			var Fx = load("res://src/engine/effects.gd")
			foe[0]["keywords"] = foe[0].get("keywords", []) + ["vulnerable"]
			ui.fx_before = Main.BattleFx.snapshot(ui.game)
			Fx.run_list(ui.game, [{"op": "grant_keyword", "keyword": "elusive", "target": "chosen"}], {"player": ui.ME, "source": mine[0]["uid"], "target": mine[1]["uid"]}, 1)
			Fx.run_list(ui.game, [{"op": "remove_keyword", "keyword": "vulnerable", "target": "chosen"}], {"player": ui.ME, "source": mine[0]["uid"], "target": foe[0]["uid"]}, 1)
			Fx.run_list(ui.game, [{"op": "tax", "cards": "hand", "amount": 1}], {"player": ui.ME, "source": mine[0]["uid"]}, 1)
			var kws = ["bloom", "thorns", "grudge"]
			for i in range(min(3, mine.size())):
				ui.game.fx.append({"t": "keyword", "uid": mine[i]["uid"], "kw": kws[i]})
			ui.game._resolve_events()
			ui._refresh()
		31, 32:
			# "fx_juice" + buffs (buff_fx.gd): your first unit buffs every ally and each one lights up in turn (31),
			# then an Everywhere buff reaches your hand and two cards are shuffled into your deck (32)
			var mine = ui.game.players[ui.ME]["board"]
			if mine.is_empty():
				return
			var Fx = load("res://src/engine/effects.gd")
			ui.fx_before = Main.BattleFx.snapshot(ui.game)
			# the buffs come from a regional card, so their plates wear its region (Juice.stat_burst)
			var from = ""
			for id in ui.db.cards:
				if str(ui.db.cards[id].get("region", "")) == ("Starweald" if n == 31 else "Crimson Reach") and str(ui.db.cards[id].get("type", "")) == "spell":
					from = id
					break
			if n == 31:
				Fx.run_list(ui.game, [{"op": "buff", "target": "all_allies", "power": 1, "health": 1}], {"player": ui.ME, "source": -1, "event_card": from}, 1)
			else:
				Fx.run_list(ui.game, [{"op": "buff", "target": "all_allies", "power": 1, "health": 0, "everywhere": true},
					{"op": "shuffle_into_deck", "card": "base:spark", "count": 2}], {"player": ui.ME, "source": -1, "event_card": from}, 1)
			ui.game._resolve_events()
			ui._refresh()
		13:
			if ui.game.phase == "block" and ui.game.priority == ui.FOE:
				ui.game.apply({"type": "block", "player": ui.FOE, "blocks": {}})
			ui._do({"type": "pass", "player": ui.ME})
		18:
			# the enemy plays a unit: it is shown big in the middle, then lands (Realmsworn 2.0 reveal)
			ui.game.players[ui.FOE]["hand"] = ["base:troll"]
			ui.game.players[ui.FOE]["mana"] = 10
			ui.game.priority = ui.FOE
			ui.game.apply({"type": "play", "player": ui.FOE, "index": 0})
			ui._refresh()
		20, 21, 22, 23:
			# card weight: a 1-mana, a 5-mana and a 9-mana unit, then the enemy's 8-mana unit (card_weight.gd)
			var ids = {20: "base:wisp", 21: "base:gorebull", 22: "base:barrowback_titan", 23: "base:frost_colossus"}
			var p = ui.FOE if n == 23 else ui.ME
			ui.game.players[p]["hand"] = [ids[n]]
			ui.game.players[p]["mana"] = 10
			ui.game.priority = p
			if p == ui.ME:
				ui._do({"type": "play", "player": ui.ME, "index": 0})
			else:
				ui.game.apply({"type": "play", "player": ui.FOE, "index": 0})
				ui._refresh()
		26:
			# heavy deaths: every unit on the table is killed; the dear ones shudder, slump and crash (card_weight.gd)
			var mine = ui.game.players[ui.ME]["board"]
			if mine.is_empty():
				return
			load("res://src/engine/effects.gd").run_list(ui.game, [{"op": "kill", "target": "all_units"}], {"player": ui.ME, "source": mine[0]["uid"]}, 1)
			ui.game._resolve_events()
			ui._refresh()
		25:
			# taking the first offered reward (reward_feel.gd take_away/fly_home)
			ui.adventure_ui._on_reward(0)
		24:
			# drawing a champion: the deck gives as the card leaves, a gold flare as it lands in the hand
			ui.game.players[ui.ME]["deck"].push_front("base:kael")
			ui.game.draw_card(ui.ME)
			ui.game._resolve_events()
			ui._refresh()
		40, 41, 42, 43, 44, 45, 46, 47, 48:
			# the animation audit's moments (flow_fx.gd): 40 a landmark lands and ticks, 41 its countdown runs out,
			# 42 equipment snaps onto your unit, 43 a Forge blow, 44 a transform, 45 the enemy draws two, 46 a new
			# round (the attack token crosses the table, a new gem), 47 cards burned off the enemy deck and your
			# discards, 48 your Nexus mends
			var mine = ui.game.players[ui.ME]["board"]
			var Fx = load("res://src/engine/effects.gd")
			ui.fx_before = Main.BattleFx.snapshot(ui.game)
			match n:
				40:
					var l = ui.game.place_landmark(ui.ME, "base:war_drum")
					if l != null:
						l["countdown"] = 3
						ui._refresh()
						ui.fx_before = Main.BattleFx.snapshot(ui.game)
						ui.game.advance_countdown(l, 1)
				41:
					for l in ui.game.players[ui.ME]["landmarks"]:
						ui.game.advance_countdown(l, max(1, int(l["countdown"])))
						break
				42:
					if not mine.is_empty():
						ui.game.equip(mine[0], "base:fang")
				43:
					if not mine.is_empty():
						Fx.run_list(ui.game, [{"op": "forge", "target": "chosen", "amount": 2}], {"player": ui.ME, "source": mine[0]["uid"], "target": mine[0]["uid"]}, 1)
				44:
					if mine.size() > 1:
						Fx.run_list(ui.game, [{"op": "transform", "target": "chosen", "card": "base:troll"}], {"player": ui.ME, "source": mine[0]["uid"], "target": mine[1]["uid"]}, 1)
				45:
					ui.game.draw_card(ui.FOE)
					ui.game.draw_card(ui.FOE)
				46:
					ui.game.round_num += 1
					var had = ui.game.players[ui.ME]["attack_token"]
					ui.game.players[ui.ME]["attack_token"] = not had
					ui.game.players[ui.FOE]["attack_token"] = had
					ui.game.players[ui.ME]["gems"] = min(10, ui.game.players[ui.ME]["gems"] + 1)
					ui.game.players[ui.ME]["mana"] = ui.game.players[ui.ME]["gems"]
				47:
					Fx.run_list(ui.game, [{"op": "mill", "amount": 2, "side": "enemy"}, {"op": "discard", "amount": 2}], {"player": ui.ME, "source": mine[0]["uid"] if not mine.is_empty() else -1}, 1)
				48:
					ui.game.players[ui.ME]["nexus"] = max(1, ui.game.players[ui.ME]["nexus"] - 8)
					ui._refresh()
					ui.fx_before = Main.BattleFx.snapshot(ui.game)
					ui.game.heal_nexus(ui.ME, 6)
			ui.game._resolve_events()
			ui._refresh()
		49:
			# the opening hand: swap two cards, they fly back into the deck and two new ones come in
			ui.game.phase = "mulligan"
			for p in range(2):
				ui.game.players[p]["mulligan_done"] = false
			while ui.game.players[ui.ME]["hand"].size() < 4:
				ui.game.players[ui.ME]["hand"].append("base:spark")
			ui._refresh()
			ui.fx_before = Main.BattleFx.snapshot(ui.game)
			ui.mulligan_pick = [0, 2]
			if ui.is_inside_tree():
				# let the opening hand lay itself out first, so the swapped cards leave from where they are shown
				await ui.get_tree().process_frame
				await ui.get_tree().process_frame
			ui._on_confirm_mulligan()
		19:
			# "fx_combat" with a huge first attacker: its blocker is overkilled and thrown off the table
			var att = ui.game.players[ui.ME]["board"][0]
			att["power"] += 8
			ui._do({"type": "pass", "player": ui.ME})
	ui.profile["settings"]["enemy_pace"] = pace

# Dev tool hook for tools/screenshot.gd: puts the UI into a named state.
func _guided_codex_shot(scenario):
	ui.saves.delete_run(ui.PROFILE)
	match scenario:
		"guided_offer":
			ui.profile.erase("tutorials")
			ui.profile.erase("tutorial_prompted")
			ui.profile["adventures"]["started"] = 0
			ui.show_menu()
		"guided_map", "guided_battle", "guided_reward":
			ui.start_guided_tutorial()
			if scenario != "guided_map":
				ui.run.enter("g1")
				ui.show_run()
				ui.game.apply({"type": "mulligan", "player": 0, "indices": []})
				ui._refresh()
			if scenario == "guided_reward":
				ui.run.state["combat"] = {"seed": 1, "history": []}
				ui.run.finish_combat(0, ui.run.state["nexus"])
				ui.show_run()
		"codex", "codex_boss", "codex_keyword", "codex_beyond", "codex_region":
			ui.menus.show_codex()
			var cs = ui.menus.codex_screen
			match scenario:
				"codex":
					cs.open("cards", "base:kael")
				"codex_region":   # a region's page: its painted crest (src/ui/region_icon.gd)
					cs.set_kind("regions")
					cs.open("regions", "The Gaslit Veil")
				"codex_boss":
					cs.set_kind("bosses")
					cs.open("bosses", "base:adv_ashen_road/f1")
				"codex_keyword":
					cs.set_kind("keywords")
					cs.open("keywords", "challenger")
				"codex_beyond":
					cs.toggle("sets", "beyond")

# Giant bosses on the road (src/adventure/giants.gd): giant_map, giant_preview (its stop's panel) and giant_vs (the
# versus page before the fight). `giant=<id>` picks which.
func _giant_road_shot(scenario):
	var which = "karghul"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("giant="):
			which = a.substr(6)
	ui.heroics_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 81)
	var nodes = ui.run.adventure()["nodes"].duplicate(true)
	var stop = Giants.spots(ui.run.adventure())[0]["id"]
	for n in nodes:
		if n["id"] == stop:
			Giants.become(n, Giants.giant(which))
	ui.run.state["map_nodes"] = nodes
	for n in nodes:   # one stop before it, so it is in view
		if (n.get("next", []) as Array).has(stop):
			ui.run.state["position"] = n["id"]
	ui.run.state["status"] = "map"
	if scenario == "giant_vs":
		ui.run.enter(stop)
		ui.start_run_battle()
		return
	ui.show_run()
	if scenario == "giant_preview":   # once the map has settled in its window
		ui.get_tree().create_timer(0.3).timeout.connect(func(): ui.adventure_ui.open_stop_preview(stop))

# A heist run (src/adventure/heist.gd): the map with its alarm, the sheet over it, the loot pages, the camp, the shop,
# a loud battle and both ends.
func _heist_shot(scenario):
	ui.profile["adventures"]["won"] = 5
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.clock_override = 1796342400
	ui.saves.delete_run(ui.PROFILE)
	ui.bounties_live = true   # a busy road: fresh tracks and wild monsters beside the alarm
	ui.monsters_live = true
	ui.night_live = true
	ui.start_mode("base:mode_grand_heist" if scenario == "heist_vault" else "base:mode_heist", "base:champ_veyra", 5)
	var goal = {"heist_start": 0, "heist_loot": 1, "heist_map_quiet": 1, "heist_vault": 4, "heist_map_out": 4, "heist_leave": 4}.get(scenario, 3)
	var kind = {"heist_camp": "healer", "heist_shop": "shop"}.get(scenario, "")
	for i in range(80):
		var s = ui.run.state
		var wins = int(s["stats"]["wins"])
		match str(s["status"]):
			"map":
				if (kind == "" and wins >= goal and scenario != "heist_battle") or s["completed"].has("vault"):
					break
				var open = ui.run.available_nodes()
				var want = open.filter(func(id): return kind != "" and (ui.run.node(id)["type"] == kind or ui.run.node(id)["next"].any(func(x): return ui.run.node(x)["type"] == kind)))
				ui.run.enter(want[0] if not want.is_empty() else open[0])
			"combat":
				if scenario == "heist_battle" and wins >= 2:
					break
				s["combat"]["rounds"] = 8 if wins == 1 else 4
				ui.run.finish_combat(0, 24)
			"reward":
				var haul = str(s["offer"]["kind"]) == "haul"
				if haul and scenario in ["heist_loot", "heist_vault"] and wins >= goal:
					break
				ui.run.choose_reward(2 if haul and wins > 1 and scenario != "heist_map_quiet" else (1 if haul else 0))
			"shop", "healer":
				if str(s["status"]) == kind:
					break
				ui.run.leave()
	if scenario in ["heist_out", "heist_caught"]:
		ui.adventure_ui.HeistUI.Heist.leave(ui.run)
		ui.run.finish_combat(0 if scenario == "heist_out" else 1, 20 if scenario == "heist_out" else 0)
	ui.show_run()
	match scenario:
		"heist_sheet", "heist_leave":
			ui.adventure_ui.HeistUI.open_sheet(ui.adventure_ui, scenario == "heist_leave")
		"heist_loot", "heist_vault":
			ui.adventure_ui._rewards_part().haul_page._pick(2 if scenario == "heist_vault" else 1)
		"heist_preview":
			ui.adventure_ui.open_stop_preview("vault")
		"heist_battle":
			ui._on_confirm_mulligan()
			ui.game.round_num = 7
			ui._refresh()

# Monster bounties (src/progression/bounties.gd): bounty_gate, bounty_new, bounty (two clues), bounty_ready (every
# clue), bounty_champion, bounty_tracks (a map with fresh tracks), bounty_travel, bounty_clue, bounty_hunt (the hunt's
# map), bounty_tool, bounty_preview, bounty_vs, bounty_battle, bounty_lair, bounty_end. `monster=<id>` picks which.
func _bounty_shot(scenario):
	var which = "redmaw"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("monster="):
			which = a.substr(8)
	var B = Main.Bounties
	ui.bounties_live = true
	ui.heroics_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["adventures"]["won"] = 0 if scenario == "bounty_gate" else 5
	ui.profile["bounties"] = {"seed": 11, "board": [which] + ["rimeantler", "fogspinner", "old_grist"].filter(func(x): return x != which).slice(0, 2), "tracking": which}
	B.case_of(ui.profile, "rimeantler")["clues"] = 1
	var c = B.case_of(ui.profile, which)
	c["clues"] = {"bounty_new": 0, "bounty_ready": 4, "bounty_tracks": 1, "bounty_travel": 1, "bounty_clue": 1}.get(scenario, 2)
	c["seen"] = c["clues"]
	var champ = "base:champ_veyra"
	if scenario in ["bounty", "bounty_gate", "bounty_new", "bounty_ready"]:
		ui.menus.show_bounties()
		return
	if scenario in ["bounty_tracks", "bounty_travel", "bounty_clue"]:
		ui.start_adventure("base:adv_undercity", champ, 7)
		var stop = str(ui.run.state["tracks"]["stops"][0])
		for n in ui.run.adventure()["nodes"]:
			if (n.get("next", []) as Array).has(stop):
				ui.run.state["position"] = n["id"]
				ui.run.state["completed"] = [n["id"]]
		if scenario == "bounty_clue":
			B.after_stop(ui.run.state, stop)
			ui.save_run()
		ui.show_run()
		if scenario == "bounty_travel":
			ui.get_tree().create_timer(0.3).timeout.connect(func(): ui.adventure_ui.open_stop_preview(stop) if ui.run.node(stop)["type"] in ["encounter", "elite"] else ui.adventure_ui.open_stop_popup(stop))
		return
	var right = scenario in ["bounty_lair", "bounty_end"]
	var tool_id = B.weakness(ui.profile, which) if right else B.tools_left(ui.profile, which).filter(func(t): return t != B.weakness(ui.profile, which))[0]
	B.prepare(ui.profile, which, tool_id)
	if scenario == "bounty_champion":
		ui.menus.show_adventure_champions("", B.mode_id())
		return
	ui.start_mode(B.mode_id(), champ, 7)
	var bosses = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "boss")
	var at = bosses[1 if scenario in ["bounty_tool", "bounty_lair", "bounty_end"] else 0]
	for n in ui.run.adventure()["nodes"]:
		if (n.get("next", []) as Array).has(at["id"]):
			ui.run.state["position"] = n["id"]
			ui.run.state["completed"] = [n["id"]]
	ui.run.state["status"] = "map"
	match scenario:
		"bounty_tool":
			B.won(ui.run, bosses[0])
			ui.show_run()
		"bounty_hunt", "bounty_preview":
			ui.show_run()
			if scenario == "bounty_preview":
				ui.get_tree().create_timer(0.3).timeout.connect(func(): ui.adventure_ui.open_stop_preview(at["id"]))
		"bounty_end":
			for b in bosses:
				Main.RunRecap.add_battle(ui.run.state, {"name": b["name"], "type": "boss", "won": true, "rounds": 5, "dealt": 30, "taken": 9, "best_hit": 12, "cards": 11, "kills": 6, "levelups": 1,
					"left": 14, "max": 24, "low": 9, "foe_left": 0, "foe_max": 40, "how": "nexus", "pic": "bounty:" + which})
			B.won(ui.run, at)
			ui.run.state["status"] = "won"
			ui.show_run()
		_:
			ui.run.enter(at["id"])
			ui.start_run_battle()
			if scenario != "bounty_vs":
				if ui.intro_node != null and is_instance_valid(ui.intro_node):
					ui.intro_node.queue_free()
					ui.intro_node = null
				for p in [ui.ME, ui.FOE]:
					ui.game.apply({"type": "mulligan", "player": p, "indices": []})
				ui._refresh()

func _rival_shot(scenario):
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.run = Main.AdventureRun.new(ui.db)
	ui.run.start("base:adv_undercity", "base:champ_veyra", 42)
	ui.run.state["race"] = true
	Main.RoadRival.begin(ui.run, "base:champ_kaito")
	var gate = scenario in ["map_rival_gate", "map_rival_boss", "map_rival_reward", "map_rival_battle", "map_rival_end"]
	for i in range(60):
		var open = ui.run.available_nodes().filter(func(id): return not ui.run.node(id).has("secret"))
		var want = Main.RoadRival.eye(ui.run.state)
		if want == "" if gate else (i >= 6 and open.size() > 1 and want != ""):
			break
		var other = open.filter(func(id): return id != want)
		_rival_stop(other[0] if not other.is_empty() else open[0])
	var last = ui.run.available_nodes()[0]
	if scenario in ["map_rival_reward", "map_rival_battle", "map_rival_end"]:
		ui.run.enter(last)
	if scenario == "map_rival_reward":
		ui.run.finish_combat(0, 30)
	elif scenario == "map_rival_end":
		ui.run.finish_combat(1, 0)
	ui.show_run()
	if scenario == "map_rival_battle":
		ui._on_confirm_mulligan()
	elif scenario == "map_rival_preview":
		ui.adventure_ui.open_stop_preview(Main.RoadRival.ID)
	elif scenario == "map_rival_boss":
		ui.adventure_ui.open_stop_preview(last)
	elif scenario == "map_rival_stop":
		var quiet = ui.run.available_nodes().filter(func(id): return not ui.run.node(id)["type"] in ["encounter", "elite", "boss"])
		if not quiet.is_empty():
			ui.adventure_ui.open_stop_popup(quiet[0])

# One stop, done the short way: the battle won, the first reward taken.
func _rival_stop(id):
	ui.run.enter(id)
	var guard = 0
	while ui.run.state["status"] != "map" and guard < 20:
		guard += 1
		match ui.run.state["status"]:
			"combat":
				ui.run.finish_combat(0, 40)
			"reward":
				ui.run.choose_reward(0)
			"event":
				ui.run.pick_event(ui.run.event_options().size() - 1)
			_:
				ui.run.leave()

# Grudge foes (src/adventure/grudges.gd): grudge_lost (the end page of the run an elite ended), then the run it comes
# back in: grudge_map, grudge_preview, grudge_battle (its first line), grudge_boss (a boss on its own road) and grudge_settled (the end page after beating it).
func _grudge_shot(scenario):
	ui.grudges_live = true
	ui.profile["grudges"] = []
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 81)
	var elite = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret"))[0]
	for id in ui.db.powers:   # a power gained on the way, for the foe to take
		if str(ui.db.powers[id].get("rarity", "")) == "epic" and Main.Grudges.stolen_power(ui.db, {"powers": [id]}, []) == id:
			ui.run.state["powers"].append(id)
			break
	_grudge_fight(elite["id"], 1)
	ui.run.state["xp_seen"] = true
	ui.show_run()
	if scenario == "grudge_lost":
		return
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.profile.erase("road_extras")   # surely comes back
	if scenario == "grudge_boss":   # on its own road: the final boss carries the grudge
		ui.heroics_live = true   # with its guard and Ultimate
		ui.profile["grudges"][0]["name"] = str(ui.db.adventures["base:adv_ashen_road"]["nodes"].filter(func(n): return n["type"] == "boss" and n.get("next", []).is_empty() and not n.has("secret"))[0]["name"]).get_slice(",", 0)
	else:
		ui.profile["grudges"][0]["name"] = "Old Clockkeeper"   # from another road
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 91)
	var stop = ui.run.state["grudge"]["stop"]
	if scenario == "grudge_map" or scenario == "grudge_preview":
		for n in ui.run.adventure()["nodes"]:   # one stop before it, so it is in view
			if (n.get("next", []) as Array).has(stop):
				ui.run.state["position"] = n["id"]
		ui.run.state["status"] = "map"
		ui.show_run()
		if scenario == "grudge_preview":
			ui.adventure_ui.open_stop_preview(stop)
	elif scenario == "grudge_battle" or scenario == "grudge_boss":
		for n in ui.run.adventure()["nodes"]:
			if (n.get("next", []) as Array).has(stop):
				ui.run.state["position"] = n["id"]
		ui.run.state["status"] = "map"
		ui.run.enter(stop)
		ui.start_run_battle()
		if ui.intro_node != null and is_instance_valid(ui.intro_node):   # (the shot skips the VS intro)
			ui.intro_node.queue_free()
			ui.intro_node = null
		for p in [ui.ME, ui.FOE]:
			if ui.game.phase == "mulligan":
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
		ui._refresh()
	else:
		_grudge_fight(stop, 0)
		ui.run.state["status"] = "won"
		ui.run.state["xp_seen"] = true
		ui.show_run()

# A deck Tamsin won with stands on Veyra's road (src/adventure/echoes.gd): on the map, in the stop preview, in battle,
# its powers as the extra reward, the end of the run.
func _echo_shot(scenario):
	ui.echoes_live = true
	ui.heroics_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["echoes"] = []
	ui.start_adventure("base:adv_ashen_road", "base:champ_tamsin", 81)
	for id in ui.db.powers:   # what that run was won with
		if str(ui.db.powers[id].get("rarity", "")) == "epic" and Main.Echoes._carries(ui.db.powers[id]) and ui.run.state["powers"].size() < int(ui.run.state.get("start_powers", 0)) + 3:
			ui.run.state["powers"].append(id)
	ui.run.state["stats"]["wins"] = 8
	ui.run.state["status"] = "won"
	Main.Echoes.record(ui.profile, ui.db, ui.run.state, ui.run.adventure(), 100)
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.profile.erase("road_extras")   # surely comes
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 91)
	var stop = ui.run.adventure()["nodes"].filter(func(n): return n.has("echo"))[0]["id"]
	for n in ui.run.adventure()["nodes"]:   # one stop before it, so it is in view
		if (n.get("next", []) as Array).has(stop):
			ui.run.state["position"] = n["id"]
	ui.run.state["status"] = "map"
	if scenario == "echo_battle":
		ui.run.enter(stop)
		ui.start_run_battle()
		if ui.intro_node != null and is_instance_valid(ui.intro_node):   # (the shot skips the VS intro)
			ui.intro_node.queue_free()
			ui.intro_node = null
		for p in [ui.ME, ui.FOE]:
			if ui.game.phase == "mulligan":
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
		ui._refresh()
		return
	if scenario == "echo_reward" or scenario == "echo_settled":
		_grudge_fight(stop, 0)
		if scenario == "echo_reward":
			for i in range(8):
				if ui.run.state["status"] == "reward" and str(ui.run.state["offer"].get("pool", "")) != Main.Echoes.POOL:
					ui.run.choose_reward(0)
		else:
			ui.run.state["status"] = "won"
			ui.run.state["xp_seen"] = true
	ui.show_run()
	if scenario == "echo_preview":
		ui.adventure_ui.open_stop_preview(stop)

# Personal goals (src/adventure/personal_goals.gd): goal_offer (the choice on the first page), goal_map (one under way),
# goal_battle, goal_gift (reached). `champ=<id>` picks whose, `goal=<0|1>` which of the two is taken.
func _goal_shot(scenario):
	var who = "base:champ_veyra"
	var take = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("champ="):
			who = a.substr(6)
		elif a.begins_with("goal="):
			take = int(a.substr(5))
	ui.personal_goals_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["sandbox"] = true   # (any champion)
	ui.start_adventure("base:adv_ashen_road", who, 91)
	ui.profile["sandbox"] = false
	if scenario == "goal_offer":
		return
	var goals = Main.PersonalGoals.offers(ui.run)
	Main.PersonalGoals.take(ui.run, goals[min(take, goals.size() - 1)])
	var g = ui.run.state["goal"]
	g["have"] = int(g["n"]) / 3
	var stop = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[0]["id"]
	match scenario:
		"goal_battle":
			for n in ui.run.adventure()["nodes"]:   # past the opening gift
				if (n.get("next", []) as Array).has(stop):
					ui.run.state["position"] = n["id"]
			ui.run.enter(stop)
			ui.start_run_battle()
			if ui.intro_node != null and is_instance_valid(ui.intro_node):   # (the shot skips the VS intro)
				ui.intro_node.queue_free()
				ui.intro_node = null
			for p in [ui.ME, ui.FOE]:
				if ui.game.phase == "mulligan":
					ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			ui._refresh()
		"goal_gift":
			g["done"] = true
			ui.run.state["goal_news"] = true
			_grudge_fight(stop, 0)
			ui.show_run()
		_:
			ui.run.state["position"] = stop
			ui.run.state["completed"] = [stop]
			ui.show_run()

# The battle at a stop ends at once: winner 0 = you, 1 = the foe.
func _grudge_fight(stop, winner):
	ui.run.state["node"] = stop
	ui.run.state["status"] = "combat"
	ui.run.state["combat"] = {"seed": 1, "history": []}
	ui.run.state["revives"] = 0
	ui.run.finish_combat(winner, 12 if winner == 0 else 0)

func screenshot_setup(scenario):
	if scenario.begins_with("settings_"):   # settings_display, settings_accessibility, ...: one Settings tab
		ui.menus.show_settings()
		var tab = scenario.trim_prefix("settings_").trim_suffix("_advanced")
		ui.menus.settings_screen.advanced_open.clear()
		if scenario.ends_with("_advanced"):   # (settings_gameplay_advanced: with its ADVANCED part open)
			ui.menus.settings_screen.open_advanced(tab)
		else:
			ui.menus.settings_screen.set_tab(tab)
		return
	if scenario.begins_with("guided_") or scenario.begins_with("codex"):   # guided adventure and Codex shots
		_guided_codex_shot(scenario)
		return
	if scenario == "win_marks" or scenario == "win_marks_picker":   # win marks: seals on portraits and adventure tiles
		ui.saves.delete_run(ui.PROFILE)
		for w in [["base:champ_veyra", "base:adv_ashen_road", 2], ["base:champ_veyra", "base:adv_frostmere", 0], ["base:champ_veyra", "base:adv_nightmare_hollowfen", 0],
				["base:champ_orla", "base:adv_crown_of_ash", 3], ["base:champ_kael", "base:adv_ashen_road", 0],
				["beyond:champ_abaket", "base:adv_crown_of_ash", 1], ["beyond:champ_ada", "base:adv_nightmare_gauntlet", 0], ["expansion1:champ_agathe", "base:adv_frostmere", 4]]:
			if ui.db.champions.has(w[0]):
				ui.progression.apply_run({"status": "won", "adventure": w[1], "champion_id": w[0], "xp": 0, "stats": {}, "prestige": w[2]})
		ui.menus.show_champion_first()
		if scenario == "win_marks":
			ui.menus.setup.set_tab("champion")
		else:
			ui.menus.setup.open_champion("base:champ_veyra")
			ui.menus.setup.open_picker()
			ui.menus.setup.picker.jump("adventures")
		return
	if scenario == "boss_lines" or scenario == "speech_bubbles":   # bosses (and with speech_bubbles your champion) talk
		ui.saves.delete_run(ui.PROFILE)
		ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 5)
		var nodes = ui.run.adventure()["nodes"]
		for n in nodes:
			if n["type"] == "boss":
				for m in nodes:
					if (m.get("next", []) as Array).has(n["id"]):
						ui.run.state["position"] = m["id"]
						ui.run.state["status"] = "map"
						ui.run.enter(n["id"])
						ui.start_run_battle()
						if ui.intro_node != null and is_instance_valid(ui.intro_node):   # (the shot skips the VS intro)
							ui.intro_node.queue_free()
							ui.intro_node = null
						for p in [ui.ME, ui.FOE]:
							if ui.game.phase == "mulligan":
								ui.game.apply({"type": "mulligan", "player": p, "indices": []})
						ui._refresh()
						if scenario == "speech_bubbles":   # as if Veyra had just been played
							ui.game.fx.append({"t": "play", "p": ui.ME, "card": str(ui.db.champions["base:champ_veyra"]["card"]), "type": "unit"})
							ui._refresh()
						return
		return
	if scenario.begins_with("banter_"):
		_banter_shot(scenario)
		return
	if scenario in ["giant_map", "giant_preview", "giant_vs"]:
		_giant_road_shot(scenario)
		return
	if scenario.begins_with("quick_"):
		_quick_length(scenario)
		return
	if scenario.begins_with("boss_choice"):
		_boss_choice_shot(scenario)
		return
	if scenario.begins_with("busy_"):   # everything switched on at once (busy_scenarios.gd)
		load("res://src/dev/busy_scenarios.gd").new(ui).shot(scenario)
		return
	if scenario.begins_with("lair_"):   # playing as a boss (lair_scenarios.gd)
		load("res://src/dev/lair_scenarios.gd").new(ui).shot(scenario)
		return
	if scenario.begins_with("bounty"):
		_bounty_shot(scenario)
		return
	if scenario.begins_with("grudge_"):
		_grudge_shot(scenario)
		return
	if scenario.begins_with("echo_"):
		_echo_shot(scenario)
		return
	if scenario.begins_with("goal_"):
		_goal_shot(scenario)
		return
	if scenario == "ultimate_grows":   # after a mid-boss: what your Ultimate gains (src/engine/heroics.gd upgrades)
		ui.saves.delete_run(ui.PROFILE)
		ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 303)
		ui.run.enter("boon0")
		ui.run.state["ult_ups"] = ["ult:head_start"]
		ui.run._grant({"choose": "ultimate", "count": 2})
		ui.show_run()
		return
	if scenario == "trial_map" or scenario == "trial_preview":   # battle trials: the map badge and the stop preview
		for s in range(300, 380):
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", s)
			ui.run.enter("boon0")
			ui.run.choose_reward(0)
			for o in ui.run.available_nodes():
				if ui.run.trial_for(ui.run.node(o)) != "":
					ui.show_run()
					if scenario == "trial_preview":
						ui.adventure_ui.open_stop_preview(o)
					return
		return
	if scenario in ["chains_preview", "chains_battle"]:   # a battle whose one extra is its chains (src/adventure/spotlight.gd)
		var kept = [ui.spotlight_live, ui.heroics_live, ui.portents_live]
		ui.spotlight_live = true
		ui.heroics_live = true
		ui.portents_live = true
		ui.saves.delete_run(ui.PROFILE)
		ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 5)
		var spots = load("res://src/adventure/spotlight.gd")
		for before in ui.run.adventure()["nodes"]:
			for to in before.get("next", []):
				if spots.of(ui.run, ui.run.node(to)) == spots.CHAINS and ui.run.state["status"] != "combat":
					ui.run.state["position"] = before["id"]
					ui.run.state["status"] = "map"
					ui.run.state["offer"] = {}
					if scenario == "chains_battle":
						ui.run.enter(to)
						ui.show_run()
						ui._on_confirm_mulligan()
						return
					ui.show_run()
					ui.adventure_ui.open_stop_preview(to)
					return
		ui.spotlight_live = kept[0]
		ui.heroics_live = kept[1]
		ui.portents_live = kept[2]
		return
	if scenario in ["portent_map", "portent_preview", "portent_battle"]:   # Portents: the map badge, the preview, the battle's chip
		var live = ui.portents_live
		ui.portents_live = true
		for s in range(300, 380):
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_frostmere", "base:starter_veyra", s)
			ui.run.enter("boon0")
			ui.run.choose_reward(0)
			var open = ui.run.available_nodes().filter(func(o): return ui.run.portent_for(ui.run.node(o)) != "")
			if open.is_empty():
				continue
			if scenario == "portent_battle":
				ui.run.enter(open[0])
				ui.show_run()
				ui._on_confirm_mulligan()
			else:
				ui.show_run()
				if scenario == "portent_preview":
					ui.adventure_ui.open_stop_preview(open[0])
			break
		ui.portents_live = live
		return
	if scenario in ["monster_map", "monster_preview", "monster_coming", "monster_battle", "monster_hunt", "monster_attack", "monster_six", "monster_taken", "monster_vs"]:
		_monster_shot(scenario)
	if scenario in ["day_map", "night_map", "night_preview", "night_battle", "night_camp", "night_rules"]:   # day and night
		var live = ui.night_live
		ui.night_live = true
		for s in range(300, 460):
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_frostmere", "base:starter_veyra", s)
			if scenario == "day_map":
				ui.show_run()
				break
			var stop = _walk_to_night("healer" if scenario == "night_camp" else "encounter")
			if stop == "":
				continue
			if scenario in ["night_map", "night_preview", "night_rules"]:
				ui.show_run()
				if scenario == "night_rules":   # what the map's chip says when it is tapped
					ui.screen_root.find_child("NightChip", true, false).pressed.emit()
				if scenario == "night_preview":
					ui.adventure_ui.open_stop_preview(stop)
			else:
				if scenario == "night_camp":
					ui.run.state["nexus"] = int(ui.run.state["max_nexus"]) / 2
				ui.run.enter(stop)
				ui.show_run()
				if scenario == "night_battle":
					ui._on_confirm_mulligan()
			break
		ui.night_live = live
		return
	if scenario in ["ground_map", "ground_preview", "ground_battle", "ground_attack", "ground_full", "ground_block"]:   # living battlefields
		var live = ui.ground_live
		ui.ground_live = true
		for s in range(300, 460):
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_frostmere", "base:starter_veyra", s)
			ui.run.enter("boon0")
			ui.run.choose_reward(0)
			var open = ui.run.available_nodes().filter(func(o): return ui.run.battlefield_for(ui.run.node(o)) != "")
			if open.is_empty():
				continue
			if scenario in ["ground_map", "ground_preview"]:
				ui.show_run()
				if scenario == "ground_preview":
					ui.adventure_ui.open_stop_preview(open[0])
			else:
				ui.run.enter(open[0])
				ui.show_run()
				ui._on_confirm_mulligan()
				_ground_table(scenario)
			break
		ui.ground_live = live
	if scenario.begins_with("mission_"):   # battles with a mission: mission_map, mission_preview, mission_intro, mission_<kind> (some rounds in)
		_mission_shot(scenario.trim_prefix("mission_"))
		return
	match scenario:
		"tournament_setup", "tournament_setup8", "tournament_bracket", "tournament_rr", "sandbox_setup":
			if scenario == "sandbox_setup":
				ui.show_sandbox()
				ui.sandbox_ui.set_first("random")
				ui.sandbox_ui.set_unshuffled(true)
				ui.sandbox_ui.show()
				return
			var tt = ui.menus.tournament()
			tt.t = null
			ui.menus.battles_tab = "tournament"
			if scenario == "tournament_setup8":   # eight decks with yours among them (UI pass 53)
				tt.format = "bracket"
				tt.size = 8
				tt.yours = "base:starter_brisa"
			elif scenario != "tournament_setup":
				tt.format = "bracket" if scenario == "tournament_bracket" else "round_robin"
				tt.size = 8 if scenario == "tournament_bracket" else 6
				tt.games = 2
				tt.yours = "base:starter_brisa" if scenario == "tournament_bracket" else ""
				tt.seed_value = 12
				tt.t = tt.Tournament.new(ui.db)
				tt.t.start(tt.format, tt.entrants(), {"seed": 12, "games": 2, "best_of": 1})
				tt.t.run_bots()
				if scenario == "tournament_bracket":
					# you win your first match, so the picture shows a bracket in progress
					var i = tt.t.next_match()
					var m = tt.t.state["matches"][i]
					tt.t.record_game(i, m["a"] if tt.t.state["entrants"][m["a"]]["you"] else m["b"])
					tt.t.run_bots()
			ui.menus.show_battles()
		"fx_combat":
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			for p in range(2):
				ui.game.players[p]["board"] = []
				ui.game.players[p]["hand"] = ui.game.players[p]["hand"].slice(0, 4)
			var mine = []
			for id in ["base:brute", "base:duelist", "base:ranger"]:
				mine.append(ui.game.summon(ui.ME, id)["uid"])
			var theirs = []
			for id in ["base:recruit", "base:troll"]:
				theirs.append(ui.game.summon(ui.FOE, id)["uid"])
			ui.game.events.clear()
			ui.game.phase = "main"
			ui.game.priority = ui.ME
			ui.game.attacking_player = -1
			ui.game.players[ui.ME]["attack_token"] = true
			ui.game.apply({"type": "attack", "player": ui.ME, "attackers": [{"attacker": mine[0]}, {"attacker": mine[1]}, {"attacker": mine[2]}]})
			ui.game.apply({"type": "block", "player": ui.FOE, "blocks": {mine[0]: theirs[0], mine[1]: theirs[1]}})
			ui._refresh()
		"fx_juice":
			# the bigger moments (battle_juice.gd): your Nexus is low (red heartbeat), the enemy's nearly gone
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			for p in range(2):
				ui.game.players[p]["board"] = []
				ui.game.players[p]["hand"] = ui.game.players[p]["hand"].slice(0, 4)
			for id in ["base:brute", "base:duelist", "base:ranger"]:
				ui.game.summon(ui.ME, id)
			for id in ["base:recruit", "base:recruit"]:
				ui.game.summon(ui.FOE, id)
			ui.game.players[ui.ME]["nexus"] = 4
			ui.game.players[ui.FOE]["nexus"] = 5
			ui.game.events.clear()
			ui.game.phase = "main"
			ui.game.priority = ui.ME
			ui._refresh()
		"fx_level_up", "level_paths":
			# Branching level-ups: Corvin and Kael on the board (fx_demo_step 4-6 level them up)
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			for p in range(2):
				ui.game.players[p]["board"] = []
				ui.game.players[p]["hand"] = ui.game.players[p]["hand"].slice(0, 3)
			for id in ["base:corvin", "base:kael", "base:brute"]:
				ui.game.summon(ui.ME, id)
			for id in ["base:recruit", "base:troll"]:
				ui.game.summon(ui.FOE, id)
			ui.game.events.clear()
			ui.game.phase = "main"
			ui.game.priority = ui.ME
			if scenario == "level_paths":
				# the path choice panel, for a screenshot
				ui.game.players[ui.ME]["board"][1]["kills"] = 2
				ui.game._settle()
			ui._refresh()
		"forge_boss", "forge_end":   # what a boss drops: said before the fight, paid at the end of the run
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 5)
			var last = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "boss" and n.get("next", []).is_empty())[0]
			if scenario == "forge_end":
				RelicForge.after_win(ui.run, last)
				ui.run.state["forge_mats"][RelicForge.CROWN] = 1
				ui.run.state["xp"] = 1400
				ui.run.state["status"] = "won"
				ui.show_run()
				return
			for n in ui.run.adventure()["nodes"]:
				if n.get("next", []).has(last["id"]):
					ui.run.state["position"] = n["id"]
			ui.run.state["status"] = "map"
			ui.show_run()
			ui.adventure_ui.open_stop_preview(last["id"])
		"forge", "forge_crown", "forge_yours", "forge_yours_edit", "forge_poor":   # the Relic Forge (src/ui/forge_screen.gd)
			for key in RelicForge.MATERIALS:
				ui.progression.add_currency(key, (2 if scenario == "forge_poor" else 23) - ui.progression.currency(key))
			ui.menus.show_forge()
			var fs = ui.menus.forge_screen
			fs.parts = {"moment": "shield", "rune": "storm", "binding": "blood", "second": ""}
			fs.own_name = ""
			if scenario == "forge_crown":
				fs.parts = {"moment": "crown", "rune": "flame", "binding": "crowd", "second": "spark"}
			fs.set_tab({"forge": "rune", "forge_crown": "second", "forge_poor": "binding"}.get(scenario, "yours"))
			if scenario == "forge_poor":
				fs.trade_from = "forge_rime"
			if scenario.begins_with("forge_yours"):
				for d in [["standard.might.lone", "Grandmother's Horn"], ["hourglass.siege.blood", ""], ["crown.flame.crowd.spark", "The Last Bonfire"], ["urn.return.first", ""], ["key.brood.plain", ""], ["lantern.wither.lone", ""]]:
					var id = RelicForge.PREFIX + d[0]
					if not RelicForge.parts_of(id).is_empty():
						ui.profile["relics"][id] = 1
						RelicForge.rename(ui.db, ui.profile, id, d[1])
				ui.profile["relic_ranks"] = {RelicForge.PREFIX + "standard.might.lone": 3}
				if scenario == "forge_yours_edit":
					fs.renaming = RelicForge.PREFIX + "crown.flame.crowd.spark"
					fs.melting = RelicForge.PREFIX + "hourglass.siege.blood"
			fs.refresh()
		"reveal_card", "reveal_power", "reveal_relic", "reveal_item", "reveal_upgrade", "reveal_champion", "reveal_loot", "reveal_common", "reveal_cache":   # reward_reveal.gd
			_reveal_shot(scenario.get_slice("_", 1))
		"team_moves", "team_moves_new":   # the book of Team Ultimates (src/ui/team_screen.gd)
			ui.team_live = true
			ui.heroics_live = true
			ui.profile.erase("teams")
			if scenario == "team_moves":
				var used = []
				for m in [["banner_charge", "Banner Charge", "veyra", "tamsin"], ["perfect_loop", "Perfect Loop", "tamsin", "corvin"], ["twin_warpath", "Twin Warpath", "veyra", "kaito"], ["banner_charge", "Banner Charge", "veyra", "tamsin"]]:
					used.append({"id": m[0], "name": m[1], "lead": ui.db.champions["base:champ_" + m[2]]["card"], "with": ui.db.champions["base:champ_" + m[3]]["card"]})
				Main.TeamBook.note_run(ui.profile, {"teams": used})
			ui.menus.show_team_moves()
			return
		"team_support":   # a second champion to choose, each with the move the pair would have
			ui.team_live = true
			ui.heroics_live = true
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
			var picks = ui.db.champions.keys().filter(func(id): return id != "base:champ_veyra" and not ui.db.champions[id].get("support_cards", []).is_empty()).slice(0, 3)
			ui.run.state["offer"] = {"kind": "champion", "options": picks, "copies": 2}
			ui.run.state["status"] = "reward"
			ui.show_run()
		"helper_cards", "helper_powers", "helper_items", "helper_allies":   # the reward helper: one offer of each tone
			ui.saves.delete_run(ui.PROFILE)
			ui.bonds_live = true
			ui.start_adventure("base:adv_ashen_road", "base:champ_tamsin", 42)
			var kind = {"helper_cards": "card", "helper_powers": "power", "helper_items": "item", "helper_allies": "champion"}[scenario]
			var by_tone = {}
			for i in range(60):
				for o in ui.run._roll_choices(kind, 3, ""):
					var says = ui.adventure_ui.helper().reason(kind, o)
					if not by_tone.has(says["tone"]):
						by_tone[says["tone"]] = o
			ui.run.state["offer"] = {"kind": kind, "options": ["good", "fair", "poor"].filter(func(t): return by_tone.has(t)).map(func(t): return by_tone[t]), "copies": 2}
			ui.run.state["status"] = "reward"
			ui.show_run()
		"gilded", "gilded_empty", "gilded_reward", "gilded_shop", "golden_map", "golden_preview", "golden_combat", "golden_fled":   # src/adventure/gilded.gd
			ui.gilded_live = true
			ui.profile.erase("gilded")
			if scenario == "gilded_empty":
				ui.menus.show_gilded()
				return
			if scenario == "gilded":   # a filled page and a started one in one region, a few cards in two more
				var kept = {}
				for id in ui.db.content_card_ids():
					var c = ui.db.cards[id]
					if Main.Gilded.item_for(ui.db, id) == "" or not c.get("reward_pool", false):
						continue
					var region = GildedBook.region_of(ui.db, id)
					if not kept.has(region) and kept.size() >= 3:
						continue
					kept[region] = kept.get(region, [])
					if kept[region].size() < [11, 3, 5][kept.keys().find(region)]:
						kept[region].append(id)
				var ids = []
				for region in kept:
					ids += kept[region]
				GildedBook.note_run(ui.db, ui.profile, {"golden_won": 2, "deck": ids.map(func(id): return ui.db.with_item(id, Main.Gilded.item_for(ui.db, id)))})
				ui.menus.show_gilded()
				return
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
			ui.run.enter("boon0")
			ui.run.choose_reward(0)
			if scenario.begins_with("golden"):
				var stop = ui.run.adventure()["nodes"].filter(func(n): return n["id"] == "a1")[0]
				while not Main.Gilded.is_golden(ui.run, stop):   # a seed whose first battle is a golden foe
					ui.run.state["seed"] = int(ui.run.state["seed"]) + 1
				ui.show_run()
				if scenario == "golden_preview":
					ui.adventure_ui._on_stop("a1")
				elif scenario != "golden_map":
					ui.run.enter("a1")
					ui.show_run()
					ui._on_confirm_mulligan()
					for id in ["base:shieldbearer", "base:recruit"]:   # gold on the table and in the hand
						ui.game.summon(ui.ME, ui.db.with_item(id, Main.Gilded.ITEM_UNIT))
					ui.game.players[ui.ME]["hand"] = [ui.db.with_item("base:shieldbearer", Main.Gilded.ITEM_UNIT), "base:recruit", ui.db.with_item("base:bolt", Main.Gilded.ITEM_COST)]
					ui.game.events.clear()
					if scenario == "golden_fled":
						ui.profile["settings"]["auto_continue"] = false
						ui.game.round_num = ui.game.flee_round
						ui.game._end_round()
						ui._advance()
					ui._refresh()
				return
			ui.run.state["gold"] = 80
			ui.run.enter("a1")
			ui.run.finish_combat(0, 15)
			if scenario == "gilded_shop":
				ui.run.choose_reward(0)
				ui.run.state["position"] = "c1"
				ui.run.state["completed"] = ["a1", "b1", "c1"]
				ui.run.enter("d1")
				for item in ui.run.state["offer"]["items"]:
					if item["kind"] == "card":
						item["gilded"] = Main.Gilded.item_for(ui.db, item["id"])
						break
			else:
				var offer = ui.run.state["offer"]
				var first = offer["options"].filter(func(o): return typeof(o) == TYPE_STRING and Main.Gilded.item_for(ui.db, o) != "")[0]
				offer["gilded"] = {first: Main.Gilded.item_for(ui.db, first)}
			ui.show_run()
			ui._refresh()
		"combat":
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
		"hero_faces", "hero_faces_danger":   # the champions' painted faces (src/ui/drama/faces.gd): nearly won, nearly beaten
			ui.start_config({"name": "Koharu", "player": {"deck": "base:starter_kael"}, "enemy": {"deck": "beyond:starter_koharu"}}, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
				ui.game.players[p]["nexus"] = 4 if (p == ui.FOE) == (scenario == "hero_faces") else 20
			ui.fx_before = {}
			ui._refresh()
		"deck_top_up":   # an adventure's own deck, down to its last cards
			var dc = {"rules": Main.Combat.RULES, "name": "The Ashen Judge", "player": {"deck": "base:starter_veyra", "top_up": 10}, "enemy": {"deck": "base:starter_orla", "nexus": 60}}
			ui.start_config(dc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
				ui.game.players[p]["board"].clear()
				for id in [["base:veyra", "base:crimson_hemomancer"], ["base:orla", "base:kiln_guard"]][p]:
					ui.game.summon(p, id)
			ui.game.players[ui.ME]["hand"] = ui.game.players[ui.ME]["hand"].slice(0, 3)
			ui.game.players[ui.ME]["deck"] = ui.game.players[ui.ME]["deck"].slice(0, 2)
			ui.fx_before = {}
			ui._refresh()
		"heroics", "heroics_ready", "heroics_armed", "heroics_foe_card", "heroics_boss", "guard", "guard_last", "guard_broken":   # Ultimates and chains on a table with units on both sides
			ui.heroics_live = true
			var hc = {"name": "The Ashen Judge", "player": {"deck": "base:starter_veyra"}, "enemy": {"deck": "base:starter_orla", "personality": "control"}}
			for side in ["player", "enemy"]:
				hc[side]["ultimate"] = Heroics.ultimate_of_deck(ui.db, hc[side])
				hc[side]["chains"] = Heroics.chains()
			if scenario != "heroics":
				hc["enemy"]["guard"] = BossGuard.config(Heroics.data()["guard"], true)
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(hc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			for id in ["base:veyra", "base:recruit", "base:recruit"]:
				ui.game.summon(ui.ME, id)
				ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			for p in range(2):
				ui.game.players[p]["ult"]["points"] = 62 if p == 0 else 45
			ui.game.players[ui.ME]["counters"]["cards_played_round"] = 2
			if scenario != "heroics":
				ui.game.players[ui.ME]["ult"]["points"] = 100
				ui.game.players[ui.FOE]["ult"]["points"] = 100
			ui.game.priority = ui.ME
			if scenario in ["guard", "guard_last"]:   # guard_last: your Ultimate takes the last of it
				ui.game.players[ui.FOE]["guard"]["left"] = 5 if scenario == "guard" else 3
			if scenario == "guard_broken":
				BossGuard.wear(ui.game, ui.FOE, 99, "hit")
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
			if scenario in ["heroics_armed", "heroics_foe_card"]:   # touch: a tap on your Ultimate, or on a boss's
				ui.ult_widgets[ui.ME if scenario == "heroics_armed" else ui.FOE].pressed.emit()
			if scenario == "heroics_boss":
				ui.ai_enabled = false
				ui.game.priority = ui.FOE
				ui._do({"type": "ultimate", "player": ui.FOE})
		"team", "team_ready", "team_card", "team_three", "team_foe":   # Team Ultimates (src/engine/team_ult.gd): half charged, both ready, its card open, three partners, the enemy's
			ui.heroics_live = true
			ui.team_live = true
			var TeamUlt = load("res://src/engine/team_ult.gd")
			var with = ["base:tamsin", "base:kaito", "base:corvin"] if scenario == "team_three" else ["base:tamsin"]
			var tc = {"rules": Main.Combat.RULES, "name": "The Ashen Judge"}
			for side in ["player", "enemy"]:
				var cards = ["base:veyra"] + with
				for i in range(24):
					cards.append("base:recruit")
				tc[side] = {"cards": cards, "ultimate": Heroics.ultimate_for(ui.db.champions["base:champ_veyra"]),
					"team": TeamUlt.config(ui.db, ui.db.champions["base:champ_veyra"], cards)}
			tc["enemy"]["personality"] = "control"
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(tc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			for id in ["base:veyra", "base:recruit"] + with.slice(0, 2):
				ui.game.summon(ui.ME, id)
				ui.game.summon(ui.FOE, id if scenario == "team_foe" else "base:recruit")
			ui.game.events.clear()
			for p in range(2):
				ui.game.players[p]["ult"]["points"] = 62 if scenario in ["team", "team_three"] else 100
				var at = 0
				for kind in ui.game.players[p]["team"]["partners"]:
					var a = ui.game.players[p]["team"]["partners"][kind]
					a["points"] = int(a["need"]) if scenario not in ["team", "team_three"] else int(int(a["need"]) * [0.5, 1.0, 0.2][at])
					at += 1
				TeamUlt.tell(ui.game, p)
			ui.game.priority = ui.ME
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
			if scenario == "team_card":
				ui.ult_widgets[ui.ME].pressed.emit()
			if scenario == "team_foe":
				ui.ai_enabled = false
				ui.game.priority = ui.FOE
				ui._do({"type": "ultimate", "player": ui.FOE, "with": ui.game.players[ui.FOE]["team"]["partners"].keys()[0]})
		"boss_plan", "boss_plan_half", "boss_plan_mark", "boss_plan_stopped":   # a boss's plan for next round (src/engine/enemy_plans.gd): announced, half way stopped, after your champion, stopped
			ui.heroics_live = true
			var Plans = load("res://src/adventure/plans.gd")
			var want = Plans.plan("marked_prey" if scenario == "boss_plan_mark" else "firestorm")
			var pc = {"rules": Main.Combat.RULES, "name": "The Ashen Judge", "player": {"deck": "base:starter_veyra"},
				"enemy": {"deck": "base:starter_orla", "personality": "control", "guard": BossGuard.config(Heroics.data()["guard"], true), "nexus": 60, "plans": Plans.setup_of([want], 3)}}
			for side in ["player", "enemy"]:
				pc[side]["ultimate"] = Heroics.ultimate_of_deck(ui.db, pc[side])
				pc[side]["chains"] = Heroics.chains()
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(pc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			for id in ["base:veyra", "base:recruit", "base:recruit"]:
				ui.game.summon(ui.ME, id)
				ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			ui.game.round_num = int(ui.game.players[ui.FOE]["plans"]["due"])
			EnemyPlans.announce(ui.game)
			var lands = ui.game.players[ui.FOE]["plans"]["now"]
			if scenario in ["boss_plan_half", "boss_plan_stopped"]:
				ui.game.damage_nexus(ui.FOE, ceili(int(lands["need"]) / 2.0) if scenario == "boss_plan_half" else int(lands["need"]))
			ui.game.priority = ui.ME
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
		"tide_goal", "tide_half", "tide_turned", "tide_strike":   # a comeback goal (src/engine/turn_tide.gd): just set, half done, done, another kind
			ui.heroics_live = true
			var tc = {"rules": Main.Combat.RULES, "name": "The Pale Warden", "player": {"deck": "base:starter_veyra", "tide": Heroics.data()["tide"].duplicate(true)},
				"enemy": {"deck": "base:starter_orla"}}
			for side in ["player", "enemy"]:
				tc[side]["ultimate"] = Heroics.ultimate_of_deck(ui.db, tc[side])
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(tc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			for id in ["base:veyra", "base:recruit", "base:recruit"]:
				ui.game.summon(ui.ME, id)
			for i in range(4):
				ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			var mine = ui.game.players[ui.ME]
			ui.game.round_num = 4
			for p in range(2):
				ui.game.players[p]["gems"] = 4
				ui.game.players[p]["mana"] = 4
			mine["mana"] = 1   # some spent, so the mana that comes back shows
			mine["nexus"] = ceili(mine["max_nexus"] * 0.4)
			mine["attack_token"] = true
			ui.game.players[ui.FOE]["attack_token"] = false
			ui.game.priority = ui.ME
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
			TurnTide.begin(ui.game, "strike" if scenario == "tide_strike" else "kill")
			if scenario != "tide_goal" and scenario != "tide_strike":
				for u in ui.game.players[ui.FOE]["board"].slice(0, 1 if scenario == "tide_half" else 2):
					u["doomed"] = true
				ui.game._settle()
			ui._refresh()
		"last_stand", "last_stand_falls":   # the final round of a last stand; "_falls" stops before the blow (tools/anim_frames.gd lands it)
			ui.heroics_live = true
			var sc = {"rules": Main.Combat.RULES, "name": "The Ashen Judge", "player": {"deck": "base:starter_veyra", "last_stand": Heroics.data()["last_stand"].duplicate(), "lead": ["base:veyra"]},
				"enemy": {"deck": "base:starter_orla"}}
			sc["player"]["ultimate"] = Heroics.ultimate_of_deck(ui.db, sc["player"])
			sc["player"]["chains"] = Heroics.chains()
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(sc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
				ui.game.players[p]["gems"] = 6
				ui.game.players[p]["mana"] = 6
			for i in range(2):
				ui.game.summon(ui.ME, "base:recruit")
			for i in range(3):
				ui.game.summon(ui.FOE, "base:recruit")
			ui.game._resolve_events()
			ui.game.players[ui.ME]["nexus"] = 3
			ui.game.players[ui.FOE]["nexus"] = 14
			ui.game.priority = ui.ME
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
			if OS.get_cmdline_user_args().has("monster"):   # with a wild monster looking on
				Monster.setup(ui.game, preload("res://src/adventure/monsters.gd").config("yeti"))
				ui.game.monster["state"] = "here"
				ui._refresh()
			if scenario == "last_stand":
				land_fatal_blow()
				ui.fx_seen = ui.game.fx.size()
				ui.fx_before = {}
				ui._refresh()
		"land_thrones", "land_bribe", "land_domino", "land_keep", "land_rewrite", "land_climb", "land_siege", "land_ultimate":
			# the ten champions of the small lands: what each one's rule adds to the table (src/ui/small_lands_ui.gd)
			var land_of = {"land_thrones": "eirlys", "land_bribe": "cosimo", "land_domino": "dominy", "land_keep": "berengar", "land_rewrite": "osbert",
				"land_climb": "maddoc", "land_siege": "gudrun", "land_ultimate": "averil"}[scenario]
			ui.heroics_live = true
			var lc = {"rules": Main.Combat.RULES, "name": "The Ashen Judge", "player": {"deck": "expansion1:starter_" + land_of}, "enemy": {"deck": "base:starter_orla"}}
			lc["player"]["ultimate"] = Heroics.ultimate_of_deck(ui.db, lc["player"])
			lc["player"]["chains"] = Heroics.chains()
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(lc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			ui.game.players[ui.ME]["gems"] = 6
			ui.game.players[ui.ME]["mana"] = 6
			ui.game.summon(ui.ME, "expansion1:" + land_of)
			ui.game.summon(ui.FOE, "base:recruit")
			ui.game._resolve_events()
			if scenario in ["land_thrones", "land_keep"]:   # both sides, to see where the badges go on each painting
				for p in range(2):
					Main.Combat.SmallLands.second_throne(ui.game, p, 50)
					Main.Combat.SmallLands.arm_nexus(ui.game, p, 3, "")
			if scenario == "land_domino":
				ui.game.players[ui.ME]["line"] = ["expansion1:tile_carrier", "expansion1:cairn_nudger"]
			ui.game.priority = ui.ME
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
		"giant", "giant_aimed", "giant_fight", "giant_broken", "giant_many", "giant_breaks", "giant_fall":   # a giant boss (src/ui/giant_ui.gd); `giant=<id>` picks which
			var which = "karghul"
			for a in OS.get_cmdline_user_args():
				if a.begins_with("giant="):
					which = a.substr(6)
			ui.heroics_live = true
			var g = Giants.giant(which)
			var gc = {"name": g["name"], "player": {"deck": "base:starter_veyra"}, "enemy": {"deck": "base:starter_orla", "personality": "control", "nexus": 60,
				"powers": Giants.powers_of(g), "giant": Giants.config(g), "guard": BossGuard.config(Heroics.data()["guard"], false)}}
			for side in ["player", "enemy"]:
				gc[side]["ultimate"] = Heroics.ultimate_of_deck(ui.db, gc[side])
				gc[side]["chains"] = Heroics.chains()
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_config(gc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			for i in range(6 if scenario == "giant_many" else 3):
				ui.game.summon(ui.ME, "base:veyra" if i == 0 else "base:recruit")
				if not scenario in ["giant_breaks", "giant_fall"]:
					ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			ui.game.priority = ui.ME
			if scenario in ["giant_breaks", "giant_fall"]:   # one good swing from losing a part, or its last one (fx_demo_step 52 to 54)
				for i in range(2 if scenario == "giant_fall" else 0):
					ui.game.apply({"type": "aim", "player": ui.ME, "part": i})
					ui.game.damage_nexus(ui.FOE, int(ui.game.players[ui.FOE]["giant"]["parts"][i]["hp"]))
				ui.game.players[ui.FOE]["nexus"] = 41
				ui.game.players[ui.FOE]["guard"].merge({"left": 4, "broken_round": -1}, true)
				ui.game.players[ui.FOE]["giant"]["parts"][2]["hp"] = 5
				ui.game.events.clear()
			elif scenario != "giant":
				ui.game.apply({"type": "aim", "player": ui.ME, "part": 2})
			if scenario == "giant_broken":
				ui.game.damage_nexus(ui.FOE, 99)
				ui.game.players[ui.FOE]["nexus"] = 38
				ui.game.apply({"type": "aim", "player": ui.ME, "part": 0})
				ui.game.damage_nexus(ui.FOE, 6)
				ui.game.events.clear()
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
			if scenario == "giant_fight":
				ui.ai_enabled = false
				ui._on_select_all()
				ui._on_attack()
		"stack":
			# spells waiting on the stack: the enemy's bolt at one of your units, your answer on top of it
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			ui.profile["settings"]["enemy_pace"] = "instant"
			var mine = ui.game.summon(ui.ME, "base:recruit")
			var theirs = ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			ui.game.stack.append({"player": ui.FOE, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
			ui.game.stack.append({"player": ui.ME, "card": "base:spark", "target": theirs["uid"], "targets": [theirs["uid"]]})
			ui.game.priority = ui.FOE
			ui.ai_enabled = false
			ui._refresh()
		"lethal_sure", "lethal_block", "lethal_win", "lethal_line", "lethal_pull", "lethal_boss", "lethal_plan", "lethal_plan_win", "lethal_defend":   # the lethal watch (src/ui/lethal_ui.gd)
			ui.profile["settings"]["enemy_pace"] = "instant"
			var lc = {"name": "The Ashen Judge", "player": {"deck": "base:starter_veyra", "nexus": 24}, "enemy": {"deck": "base:starter_orla"}}
			if scenario in ["lethal_boss", "lethal_plan", "lethal_plan_win"]:   # its guard and its Ultimate share the painting with the ribbon
				lc["enemy"]["guard"] = BossGuard.config(Heroics.data()["guard"], true)
				lc["enemy"]["ultimate"] = Heroics.ultimate_of_deck(ui.db, lc["enemy"])
			if scenario in ["lethal_plan", "lethal_plan_win"]:   # and so may its plan (src/engine/enemy_plans.gd)
				var Plans = load("res://src/adventure/plans.gd")
				lc["rules"] = Main.Combat.RULES
				lc["enemy"]["plans"] = Plans.setup_of([Plans.plan("siege_ram")], 3)
			ui.start_config(lc, 21)
			for p in range(2):
				ui.game.apply({"type": "mulligan", "player": p, "indices": []})
			ui.ai_enabled = scenario != "lethal_defend"
			var win = scenario in ["lethal_win", "lethal_line", "lethal_pull", "lethal_boss", "lethal_plan_win"]
			for i in range(3):
				ui.game.summon(ui.FOE, "base:recruit")["power"] = 1 if win else 7
			for id in ["base:veyra", "base:recruit"] + (["base:recruit", "base:recruit"] if win else []):
				ui.game.summon(ui.ME, id)["power"] = 6
			if scenario == "lethal_sure":
				ui.game.players[ui.ME]["board"].pop_back()
			if scenario == "lethal_pull":   # the only blocker has to be pulled away first
				for p in range(2):
					ui.game.players[p]["board"].resize(2 if p == ui.ME else 1)
				ui.game.players[ui.ME]["board"][1]["power"] = 1
				ui.game.players[ui.ME]["board"][1]["keywords"].append("challenger")
			ui.game.events.clear()
			ui.game.priority = ui.ME
			ui.game.players[ui.ME]["nexus"] = 24 if win else 13
			ui.game.players[ui.FOE]["nexus"] = 5 if win else 30
			if scenario in ["lethal_plan", "lethal_plan_win"]:
				ui.game.round_num = int(ui.game.players[ui.FOE]["plans"]["due"])
				ui.game.first_attacker = ui.ME if ui.game.round_num % 2 == 1 else ui.FOE   # the round is yours, the next one the enemy's
				EnemyPlans.announce(ui.game)
			if scenario == "lethal_defend":
				ui.game.players[ui.FOE]["attack_token"] = true
				ui.game.priority = ui.FOE
				ui.game.apply({"type": "attack", "player": ui.FOE, "attackers": ui.game.players[ui.FOE]["board"].map(func(u): return {"attacker": u["uid"]})})
			ui.fx_seen = ui.game.fx.size()
			ui.profile["settings"]["effects"] = "off"
			ui._refresh()
			if scenario in ["lethal_line", "lethal_pull"]:
				ui._board_part()._on_select_all()
		"respond":
			# the answer window: the enemy's bolt waits on the stack and you hold a spell that can answer it
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			ui.game.phase = "main"
			var mine = ui.game.summon(ui.ME, "base:recruit")
			ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			ui.game.players[ui.ME]["hand"].append("base:spark")
			ui.game.players[ui.ME]["mana"] = 5
			ui.game.stack.append({"player": ui.FOE, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
			ui.game.priority = ui.ME
			ui.ai_enabled = false
			ui._refresh()
		"respond_attack":
			# the answer window when the enemy attacks: block, or answer with a spell first
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			ui.game.phase = "main"
			ui.game.summon(ui.ME, "base:recruit")
			var att = ui.game.summon(ui.FOE, "base:recruit")
			var att2 = ui.game.summon(ui.FOE, "base:recruit")
			ui.game.events.clear()
			ui.game.players[ui.ME]["hand"].append("base:spark")
			ui.game.players[ui.ME]["mana"] = 5
			ui.game.attacks = [{"attacker": att["uid"], "blocker": -1, "was_blocked": false}, {"attacker": att2["uid"], "blocker": -1, "was_blocked": false}]
			ui.game.attacking_player = ui.FOE
			ui.game.phase = "block"
			ui.game.priority = ui.ME
			ui.ai_enabled = false
			ui._refresh()
		"deck_view", "deck_view_discard", "deck_view_enemy":
			# the deck and discard panel on one of its tabs, with a few cards in both discard piles
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			for pair in [[ui.ME, "base:spark", "cast"], [ui.ME, "base:bolt", "cast"], [ui.ME, "base:recruit", "discard"], [ui.FOE, "base:bolt", "cast"], [ui.FOE, "base:spark", "mill"]]:
				ui.game.to_grave(pair[0], pair[1], pair[2])
			ui.game.players[ui.ME]["dead"].append("base:recruit")
			ui.game.players[ui.FOE]["dead"].append("base:recruit")
			ui.toggle_deck_view({"deck_view": "draw", "deck_view_discard": "discard", "deck_view_enemy": "enemy"}[scenario])
		"battle_menu":
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			ui.toggle_battle_menu()
		"mulligan":
			ui.start_game("base:enc_hours", 21)
		"map_progress":   # a few stops in: the road walked so far is gold
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
			for stop in ["boon0", "a1", "ally0"]:
				ui.run.enter(stop)
				if ui.run.state["status"] == "combat":
					ui.run.finish_combat(0, 15)
				var guard = 0
				while ui.run.state["status"] == "reward" and guard < 6:
					ui.run.choose_reward(0)
					guard += 1
			ui.run.state["status"] = "map"
			ui.show_run()
		"map_hunter", "map_hunter_far", "map_hunter_near", "map_hunter_preview", "map_hunter_stop", "map_hunter_reward":
			# the map Hunter (src/adventure/map_hunter.gd): on your trail, before the road's start, close enough to turn on,
			# its preview, a quiet stop's card with it right behind you, and its reward
			ui.saves.delete_run(ui.PROFILE)
			ui.run = Main.AdventureRun.new(ui.db)   # (a 3-star road, still locked for this profile)
			ui.run.start("base:adv_undercity", "base:champ_veyra", 42)
			ui.run.set_hunter(true)
			for i in range({"map_hunter_far": 1, "map_hunter_stop": 5}.get(scenario, 6)):
				var next_stop = ui.run.available_nodes()[0]
				ui.run.state["completed"].append(next_stop)
				ui.run.state["position"] = next_stop
			var hunter = ui.run.state["hunter"]
			hunter["lead"] = {"map_hunter": 3, "map_hunter_far": 5, "map_hunter_stop": 1}.get(scenario, 2)
			if scenario == "map_hunter_reward":
				ui.run.enter("~hunter")
				ui.run.finish_combat(0, 30)
			ui.show_run()
			if scenario == "map_hunter_preview":
				ui.adventure_ui.open_stop_preview("~hunter")
			elif scenario == "map_hunter_stop":
				var quiet = ui.run.available_nodes().filter(func(id): return not ui.run.node(id)["type"] in ["encounter", "elite", "boss"])
				if not quiet.is_empty():
					ui.adventure_ui.open_stop_popup(quiet[0])
		"risk_reward", "risk_reward_power", "risk_page", "risk_page_card", "risk_battle", "risk_doubled", "risk_lost":
			# Risk it for more (src/adventure/risk_it.gd): the reward page with its button, the page it opens (an elite's
			# power, a battle's card), the battle, the doubled reward and the map after a lost one
			ui.saves.delete_run(ui.PROFILE)
			ui.run = Main.AdventureRun.new(ui.db)
			ui.run.start("base:adv_crown_of_ash", "base:champ_veyra", 42)
			ui.run.set_risk(true)
			var power = scenario in ["risk_reward_power", "risk_page"]
			var won = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == ("elite" if power else "encounter") and not n.has("secret") and n["reward"].get("choose", "") == ("power" if power else "card"))[0]
			ui.run.state["position"] = ui.run.adventure()["nodes"].filter(func(n): return n.get("next", []).has(won["id"]))[0]["id"] if ui.run.adventure()["nodes"].any(func(n): return n.get("next", []).has(won["id"])) else ""
			ui.run.state["node"] = won["id"]
			ui.run.state["status"] = "combat"
			ui.run.state["combat"] = {"seed": 1, "history": []}
			ui.run.finish_combat(0, 24)
			ui.adventure_ui.risking = scenario.begins_with("risk_page")
			if scenario in ["risk_battle", "risk_doubled", "risk_lost"]:
				RiskIt.take(ui.run)
			if scenario in ["risk_doubled", "risk_lost"]:
				ui.run.finish_combat(0 if scenario == "risk_doubled" else 1, 18)
			ui.show_run()
			if scenario == "risk_battle":
				ui._on_confirm_mulligan()
		"recruit_choice", "recruit_choice_relic", "recruit_choice_grudge", "recruit_preview", "recruit_battle", "recruit_deck":
			# Recruit your enemies (src/adventure/recruits.gd): the choice after a beaten elite (with a relic as its loot; a
			# grudge foe with a long power), an elite's preview, its captain in battle, and in the run viewer's deck
			ui.saves.delete_run(ui.PROFILE)
			ui.run = Main.AdventureRun.new(ui.db)
			ui.run.start("base:adv_frostmere" if scenario == "recruit_choice_relic" else "base:adv_crown_of_ash", "base:champ_veyra", 42)
			ui.run.set_recruiting(true)
			var elites = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret") and n["reward"].has("choose"))
			var elite = elites[0]
			for n in elites:
				if (n["reward"]["choose"] == "relic") == (scenario == "recruit_choice_relic"):
					elite = n
					break
			if scenario == "recruit_choice_grudge":
				var long = ""
				for id in ui.db.powers:
					var p = ui.db.powers[id]
					if str(id).contains(":foe_") and Recruits.carries(p) and str(p["text"]).length() > str(ui.db.powers.get(long, {}).get("text", "")).length():
						long = id
				elite["grudge"] = {"key": "shot", "name": elite["name"], "title": "the Unbeaten", "stolen": [long], "wins": 1}
			ui.run.state["position"] = ui.run.adventure()["nodes"].filter(func(n): return n.get("next", []).has(elite["id"]))[0]["id"]
			if scenario == "recruit_preview":
				ui.show_run()
				ui.adventure_ui.open_stop_preview(elite["id"])
				return
			ui.run.state["node"] = elite["id"]
			ui.run.state["status"] = "combat"
			ui.run.state["combat"] = {"seed": 1, "history": []}
			ui.run.finish_combat(0, 24)
			if scenario in ["recruit_battle", "recruit_deck"]:
				var joined = Recruits.offered(ui.run)["card"]
				ui.run.recruit_elite()
				ui.run.state["status"] = "map"   # (past the Oath that follows it)
				ui.run.state["offer"] = {}
				if scenario == "recruit_deck":
					ui.show_run()
					ui.open_run_viewer("deck")
					return
				var fight = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[-1]["id"]
				ui.run.state["position"] = ui.run.adventure()["nodes"].filter(func(n): return n.get("next", []).has(fight))[0]["id"]
				ui.run.enter(fight)
				ui.show_run()
				ui._on_confirm_mulligan()
				ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})   # (its own pause would come after the play)
				ui.game.players[ui.ME]["mana"] = 10
				ui.game.players[ui.ME]["hand"].append(joined)
				ui._do({"type": "play", "player": ui.ME, "index": ui.game.players[ui.ME]["hand"].size() - 1})
				return
			ui.show_run()
		"heist_start", "heist_map", "heist_map_quiet", "heist_map_out", "heist_sheet", "heist_leave", "heist_loot", "heist_vault", "heist_preview", "heist_camp", "heist_shop", "heist_battle", "heist_out", "heist_caught":
			_heist_shot(scenario)
		"map_rival", "map_rival_preview", "map_rival_stop", "map_rival_gate", "map_rival_boss", "map_rival_reward", "map_rival_battle", "map_rival_end":
			# the road rival (src/adventure/road_rival.gd): racing you along the map, their preview, a stop's card that says
			# what they take, waiting before the last boss, the boss's preview, the prize for beating them, the duel, the end page
			_rival_shot(scenario)
		"map_up":   # the map running from the bottom to the top
			ui.adventure_ui.map_direction = "up"
			screenshot_setup("map")
		"map_popup":
			# PoC's flow: a non-battle stop's small TRAVEL card over the map
			screenshot_setup("map")
			var first = ui.run.available_nodes()
			if not first.is_empty() and ui.is_inside_tree():
				ui.get_tree().create_timer(0.3).timeout.connect(ui.adventure_ui.open_stop_popup.bind(first[0]))
		"map_preview", "map_preview_elite", "map_drawer":
			# the map with a battle's preview open (an elite's for map_preview_elite, UI pass 55), or with the run
			# panel's drawer open
			screenshot_setup("map")
			if scenario != "map_drawer":
				var kinds = ["elite"] if scenario == "map_preview_elite" else ["encounter", "elite", "boss"]
				var battles = ui.run.adventure()["nodes"].filter(func(n): return n["type"] in kinds and not ui.run.is_hidden(n))
				if not battles.is_empty():
					ui.adventure_ui.open_stop_preview(battles[0]["id"])
			else:
				ui.adventure_ui.toggle_drawer()
		"mulligan_swap":
			# two cards marked to go back
			ui.start_game("base:enc_hours", 21)
			ui.mulligan_pick = [0, 2]
			ui._refresh()
		"mythic_combat":
			# Power Fantasy at Mythic: scaled stats in hand and on the board
			ui.profile["settings"]["power_fantasy"] = "base:power_mythic"
			ui.profile["settings"]["power_preset"] = "base:preset_mythic"
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			ui.game.players[ui.ME]["hand"] = ["base:veyra", "base:recruit", "base:troll", "base:bolt"]
			for id in ["base:veyra", "base:brute"]:
				ui.game.summon(ui.ME, id)
			for id in ["base:troll", "base:recruit"]:
				ui.game.summon(ui.FOE, id)
			ui.game.events.clear()
			ui.profile["settings"]["power_fantasy"] = Main.PowerFantasy.NORMAL
			ui.profile["settings"]["power_preset"] = Main.PowerDials.DEFAULT_PRESET
			ui._refresh()
		"battle":
			# the enemy must answer at once here, or the loop below waits on its paced moves
			var pace = ui.playback_speed()
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			var bot = Main.AIPlayer.new("midrange")
			var steps = 0
			while steps < 400 and ui.game.phase != "over" and not (ui.game.round_num >= 5 and ui.game.priority == ui.ME and ui.game.phase == "main"):
				steps += 1
				ui._do(bot.choose(ui.game, ui.ME))
			ui.profile["settings"]["enemy_pace"] = pace
			ui._refresh()
		"choice", "cards_rules":
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			if ui.game.phase == "mulligan":   # in the tree the enemy keeps its hand after a pause: do it now
				ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})
			ui.game.players[ui.ME]["hand"] = ["base:wild_conjuring", "base:haggle", "base:letters_home", "base:colossus", "base:reed_stalker", "base:oathstone_golem"]
			ui.game.players[ui.ME]["gems"] = 10
			ui.game.players[ui.ME]["mana"] = 10
			ui.game.priority = ui.ME
			if scenario == "choice":
				ui._do({"type": "play", "player": ui.ME, "index": 0})
				if ui.game.priority == ui.FOE and not ui.game.stack.is_empty():
					ui.game.apply({"type": "pass", "player": ui.FOE})
				ui._refresh()
			else:
				ui._do({"type": "play", "player": ui.ME, "index": 1})
				ui._do({"type": "play", "player": ui.ME, "index": 1})
				if ui.game.priority != ui.ME:
					ui._advance()
				var g = ui.game
				if not g.stack.is_empty():
					g.apply({"type": "pass", "player": ui.FOE})
				ui._refresh()
		"keyword_opening":   # an opening hand of cards with keywords
			ui.start_game("base:enc_hours", 21)
			ui.game.players[ui.ME]["hand"] = ["base:shieldbearer", "base:gorm", "base:oath_plate", "base:knight_errant"]
			ui._refresh()
		"phone_crowd", "phone_effects", "phone_quiet", "keyword_cards", "keyword_hand":   # (keyword_cards: with keywords in your hand too; keyword_hand: eight such cards)
			# full rows of units that carry a lot (the one badge of phone_table.gd's bigger cards), one of them opened
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			if ui.game.phase == "mulligan":
				ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})
			for p in [ui.ME, ui.FOE]:
				for id in ["base:brute", "base:recruit", "base:hedgerow_archer", "base:shieldbearer", "base:recruit", "base:brute"]:
					if ui.game.players[p]["board"].size() < (2 if scenario == "phone_quiet" else 6):
						ui.game.summon(p, id)
				for i in range(ui.game.players[p]["board"].size()):
					var u = ui.game.players[p]["board"][i]
					u["ready"] = true
					u["keywords"] += [["barrier", "tough", "overwhelm", "regeneration", "fearsome"], ["quick_attack", "lifesteal"], ["vulnerable", "tough"], [], ["elusive", "barrier", "spellshield", "ephemeral"], ["challenger"]][i]
					if i in [0, 2]:
						u["stunned"] = i == 2
						u["power_temp"] += 2
			if scenario.begins_with("keyword_"):
				var held = ["base:shieldbearer", "base:gorm_2", "base:oath_plate", "base:bolt", "base:knight_errant"]
				if scenario == "keyword_hand":
					held += ["base:hedgerow_archer", "base:prototype_seven", "base:moor_hound"]
				ui.game.players[ui.ME]["hand"] = held.filter(func(id): return ui.db.cards.has(id))
				ui.game.players[ui.ME]["mana"] = 10
			ui.game.events.clear()
			ui.game.phase = "main"
			ui.game.priority = ui.ME
			ui.game.players[ui.ME]["attack_token"] = true
			ui.fx_seen = ui.game.fx.size()
			ui._refresh()
			if scenario == "phone_effects":
				ui._board_part().open_effects(ui.game.players[ui.ME]["board"][0]["uid"])
		"star_choice":
			# a star power that lets you choose one (op choose_one), with a meter under the deck pile
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			if ui.game.phase == "mulligan":
				ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})
			ui.game.players[ui.ME]["powers"] = ["base:star_orla_4", "base:star_kaito_6"]
			ui.game.players[ui.ME]["counters"]["orla_masterwork"] = 3
			for id in ui.db.powers:
				var picks = ui.db.powers[id].get("abilities", []).filter(func(a): return str(a["effects"][0].get("op", "")) == "choose_one")
				if ui.db.powers[id].get("kind", "") == "star_power" and not picks.is_empty() and picks[0]["effects"][0]["options"].size() == 3:
					preload("res://src/engine/effects.gd").run_list(ui.game, picks[0]["effects"], {"player": ui.ME, "source": -1, "power": id})
					break
			ui.game.priority = ui.ME
			ui._refresh()
		"sandbox", "sandbox_battle":
			ui.show_sandbox()
			ui.sandbox_ui.load_encounter("base:enc_showcase")
			ui.sandbox_ui.config["player"]["board"] = ["base:troll", "base:war_drum"]
			ui.sandbox_ui.config["enemy"]["gems"] = 10
			ui.sandbox_ui.show()
			if scenario == "sandbox_battle":
				ui.sandbox_ui.start()
				ui._on_confirm_mulligan()
				ui.show_state = false
				ui._refresh()
		"battle_history":
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			var hb1 = Main.AIPlayer.new("aggressive")
			var hb2 = Main.AIPlayer.new("aggressive")
			var k = 0
			while k < 600 and ui.game.phase != "over" and ui.game.round_num < 5:
				k += 1
				var who = ui.game.priority
				if ui.game.phase == "mulligan":
					who = ui.ME if not ui.game.players[ui.ME]["mulligan_done"] else ui.FOE
				ui.game.apply(hb1.choose(ui.game, ui.ME) if who == ui.ME else hb2.choose(ui.game, ui.FOE))
				ui._record_board()   # each move, as the table would have recorded it
			ui._reset_animation_memory()
			ui.fx_before = {}
			ui.board_history_open = true
			ui._refresh()
		"victory", "defeat":
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			_play_out(scenario == "defeat")
		"champions":
			ui.progression.add_xp("base:champ_veyra", 2500)
			ui.progression.grant_relic("base:relic_old_tome")
			ui.progression.equip_relic("base:champ_veyra", 0, "base:relic_crimson_vial")
			ui.progression.equip_relic("base:champ_veyra", 1, "base:relic_old_tome")
			ui.menus.show_champions("base:champ_veyra")
		"champion_list", "champion_list_new":
			if scenario == "champion_list_new":   # champions the unlock ladder just opened wear NEW (UI pass 59)
				var ids = ui.db.champions.keys()
				ids.sort_custom(func(a, b): return str(ui.db.champions[a]["name"]) < str(ui.db.champions[b]["name"]))
				ui.profile["new_champions"] = [ids[1], ids[3], ids[4], ids[9]]
			ui.menus.show_champions()
		"champion_relics", "champion_prestige", "champion_stars":
			# the champion page with prestige, a signature relic and a carried treasure (Thomas, 2026-12-08)
			var vid = "base:champ_veyra"
			ui.progression.add_xp(vid, 25000)
			ui.profile["prestige"] = {vid: {"tier": 2, "lit": 3}}
			var loot = ui.progression.all_treasures()
			if not loot.is_empty():
				ui.progression.add_to_treasury(loot[0])
				ui.progression.choose_treasure(vid, loot[0])
			ui.menus.champion_tab = "gameplan" if scenario == "champion_prestige" else "relics"
			if scenario == "champion_stars":
				ui.menus.show_constellation(vid, ui.menus.show_champions.bind(vid))
			else:
				ui.menus.show_champions(vid)
		"create":   # the making tools as picture tiles
			ui.menus.show_create()
		"notices":   # pop-up notices over a page, with the keyboard's key hints
			ui.menus.show_champions("base:champ_veyra")
			ui.shell.show_keys(true)
			if ui.toasts != null:
				for n in [ui.toasts.quest_notice(ui.goals.achievements()[0]), {"kind": "quest", "title": "QUEST COMPLETE", "line": "Win 3 adventures", "go": "quests", "icon": "coin"},
						{"kind": "champion", "title": "CHAMPION UNLOCKED", "line": "Ysolde, Rime Oracle", "go": "champion", "id": "base:champ_ysolde", "icon": "star"}]:
					ui.toasts.waiting.append(n)
				ui.toasts._next()
		"home_fresh":   # the home with no saved run
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.show_menu()
		"world_map", "world_map_panel", "world_map_beyond", "run_code":
			ui.progression.add_xp("base:champ_veyra", 2500)
			ui.profile["last_champion"] = "base:champ_veyra"
			ui.saves.delete_run(ui.PROFILE) if scenario == "run_code" else null
			ui.menus.world_map().open("base:champ_veyra")
			if scenario == "run_code":   # the shared-run box with a code pasted (src/ui/run_code_panel.gd)
				ui.open_run_code(Main.RunCode.make(ui.db, {"kind": "adventure", "id": "base:adv_ashen_road", "champion": "base:champ_veyra",
					"seed": 424242, "setup": ui.run_code_setup(), "content": ui.db.content_key}))
			if scenario == "world_map_panel":
				ui.menus.world_map().open_place("crimson_reach")
			elif scenario == "world_map_beyond":
				ui.menus.world_map().set_map("beyond_realms")
		"pair_partner", "pair_world_map", "pair_setup":   # two champions on one adventure (src/ui/pair_ui.gd)
			var pair = _pair_ready()
			ui.saves.delete_run(ui.PROFILE)
			var wm = ui.menus.world_map()
			wm.open(pair[0])
			if scenario != "pair_partner":
				load("res://src/ui/pair_ui.gd").remember(ui, pair[0], pair[1])
				wm.open_place("crimson_reach")
			if scenario == "pair_partner":
				wm.open_partners()
			elif scenario == "pair_setup":
				wm.more_options()
		"pair_run_map", "pair_battle", "pair_battle_hurt", "pair_battle_over", "pair_won", "pair_deck", "pair_reward", "pair_shop", "pair_fuse":   # their run: the road, a fight, the end
			var two = _pair_ready()
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", two[0], 42, two[1])
			if scenario == "pair_run_map":
				return
			ui.run.enter("boon0")
			ui.run.choose_reward(0)
			if scenario == "pair_deck":
				ui.show_run()
				ui.open_run_viewer("champion")
				return
			ui.run.enter("a1")
			if scenario.begins_with("pair_battle"):
				ui.show_run()
				ui.profile["settings"]["enemy_pace"] = "instant"
				ui._on_confirm_mulligan()
				while not ui.game.choices.is_empty():
					ui._do({"type": "choose", "player": ui.ME, "index": 0})
				if scenario == "pair_battle_over":
					_play_out()
				if scenario == "pair_battle_hurt":
					ui.game.players[ui.ME]["mana"] = 10
					for c in ["base:veyra", "base:grask", "base:shieldbearer"]:
						ui.game.summon(ui.ME, c)
					ui.game.players[ui.ME]["nexus"] = 8
					ui.game.events.clear()
					ui.game.choices.clear()
					ui._refresh()
				return
			ui.run.finish_combat(0, 15)
			if scenario == "pair_reward":
				ui.show_run()
				return
			if scenario == "pair_shop":
				ui.run.choose_reward(0)
				ui.run.state["position"] = "c1"
				ui.run.state["completed"] = ["a1", "b1", "c1"]
				ui.run.enter("d1")
				ui.run.state.merge({"gold": 1480, "rerolls": 3, "revives": 2}, true)   # everything the run bar can hold
				ui.show_run()
				return
			if scenario == "pair_fuse":   # the camp's Fuse page, a card of each champion on the forge
				ui.run.choose_reward(0)
				ui.run.state["node"] = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "healer")[0]["id"]
				ui.run.state["status"] = "healer"
				ui.show_run()
				ui.adventure_ui._stops_part().show_fuse()
				var page = ui.adventure_ui._stops_part().fuse_page
				for c in page.parts().slice(0, 2):
					page._on_card(c["entries"][-1]["base"])
				return
			ui.run.state["status"] = "won"
			ui.run.state["xp"] = 1400
			ui.run.state["recap"] = {"battles": [
				{"name": "Pit Hounds", "won": true, "rounds": 5, "biggest_hit": 9, "plays": {"base:shieldbearer": 3}, "heroes": {"base:veyra": {"dmg": 14, "kills": 2, "plays": 1}, "base:grask": {"dmg": 9, "kills": 1, "plays": 1, "levels": 1}}},
				{"name": "The Crimson Champion", "won": true, "foe": "base:brute", "type": "boss", "dealt": 31, "taken": 6, "rounds": 7, "biggest_hit": 15, "plays": {"base:shieldbearer": 3}, "heroes": {"base:veyra": {"dmg": 21, "kills": 3, "plays": 1, "levels": 1, "ults": 1}, "base:grask": {"dmg": 26, "kills": 4, "plays": 2, "levels": 1, "ults": 1}}}]}
			ui.show_run()
		"showroom", "showroom_new", "showroom_max":   # the champion page's first section (src/ui/champion_showroom.gd)
			ui.saves.delete_run(ui.PROFILE)
			var sid = "base:champ_veyra"
			ui.profile["constellations"] = {}
			ui.profile["prestige"] = {}
			ui.profile["journeys"] = {}
			if scenario != "showroom_new":
				ui.progression.add_xp(sid, 25000)
				for k in ["star_crystals", "nova_crystals", "gemstones", "stardust", "fragments:" + sid]:
					ui.progression.add_currency(k, 2000 if scenario == "showroom_max" else 400)
				ui.progression.grant_relic("base:relic_whetstone")
				ui.progression.equip_relic(sid, 0, "base:relic_whetstone")
				var con = ui.progression.active_constellation(sid)
				for n in ui.db.constellations[con]["nodes"]:
					if scenario == "showroom_max" or n["id"] in ["s1", "s2", "s3", "b_blessing"]:
						ui.progression.unlock_node(con, n["id"])
				ui.profile["journeys"] = {sid: {"done": [0]}}
			ui.menus.champion_tab = "showroom"
			ui.menus.show_champions(sid)
		"dark_map", "dark_place", "dark_next", "dark_all", "dark_heart", "dark_freed_place", "dark_story", "dark_dawn", "dark_run", "dark_battle", "dark_end", "dark_night_map", "dark_night_battle":
			dark_shot(scenario)   # the Encroaching Dark (src/ui/dark_ui.gd)
		"trips", "trips_mission", "trips_pick", "trips_story", "trips_stories", "trips_keepsakes", "trips_new":
			trips_shot(scenario)   # expeditions (src/ui/expeditions_screen.gd)
		"field_guide", "field_guide_new", "feature_card", "feature_card_battle", "feature_card_camp", "feature_card_monster", "feature_card_forge", "feature_card_modes":
			intro_shot(scenario)   # the newer features one at a time (src/ui/feature_cards.gd, feature_guide.gd)
		"keep", "keep_new", "keep_built", "keep_grand", "keep_story":
			keep_shot(scenario)   # your stronghold (src/ui/stronghold_screen.gd)
		"whats_new", "whats_new_last", "whats_new_long", "whats_new_notice", "whats_new_guide":
			whats_new_shot(scenario)   # the picture tour after an update (src/ui/whats_new.gd)
		"champion_deck", "champion_looks", "champion_marks":
			ui.progression.add_xp("base:champ_veyra", 2500)
			ui.menus.champion_tab = scenario.trim_prefix("champion_")
			ui.menus.show_champions("base:champ_veyra")
		"champion_gameplan":
			ui.progression.add_xp("base:champ_veyra", 2500)
			ui.menus.champion_tab = "gameplan"
			ui.menus.show_champions("base:champ_veyra")
			ui.menus._scroll_to(ui.menus.detail_scroll, ui.screen_root.find_child("GameplanBody", true, false))
		"champion_ratings":   # the Overview from its top: the three ratings and what they were measured from
			ui.menus.champion_tab = "gameplan"
			ui.menus.show_champions("base:champ_veyra")
		"roster_ratings_all":   # the same with every champion unlocked (the What's new picture)
			ui.profile["sandbox"] = true
			ui.profile["settings"]["all_stars"] = true
			ui.menus.champion_sort = "power"
			ui.menus.show_roster()
		"roster_ratings":   # the champion list, the strongest first
			ui.menus.champion_sort = "power"
			ui.menus.filters_open = true
			ui.menus.show_roster()
		"favourites":   # the champion list with a few favourites on top (src/progression/favourites.gd)
			ui.profile["favourites"] = ui.db.champions.keys().slice(3, 7)
			ui.menus.show_roster()
		"surprise", "surprise_home", "surprise_map":   # "Surprise me": its three cards, and where its button stands
			ui.saves.delete_run(ui.PROFILE)
			ui.profile["adventures"]["started"] = 4
			if scenario == "surprise_map":
				ui.menus.world_map().open("base:champ_veyra")
			else:
				ui.menus.show_menu()
			if scenario == "surprise":
				ui.open_surprise()
				ui.surprise_panel.rng = load("res://src/engine/rng.gd").new(11)
				ui.surprise_panel.deal()
		"champion_record":
			# the Record tab with a few adventures won and lost (run history in memory only)
			var advs = ui.db.adventures.keys().filter(func(x): return not ui.db.adventures[x].get("hidden", false))
			advs.sort_custom(func(x, y): return int(ui.db.adventures[x].get("difficulty", 0)) + (100 if ui.db.adventures[x].get("nightmare", false) else 0) \
				> int(ui.db.adventures[y].get("difficulty", 0)) + (100 if ui.db.adventures[y].get("nightmare", false) else 0))
			for i in range(min(6, advs.size())):
				ui.progression.record("base:champ_veyra")["adventures"][advs[i * 3 % advs.size()]] = {"won": [1, 0, 3, 2, 0, 4][i], "lost": [1, 2, 1, 0, 3, 1][i]}
			for i in range(6):
				ui.run_history.runs.append({"status": ["won", "lost", "won", "abandoned", "won", "lost"][i], "champion": "base:champ_veyra",
					"adventure": advs[0], "stats": {"wins": 5 + i}, "totals": {"dealt": 60 + 13 * i, "best_hit": 6 + i}, "battles": [{"rounds": 6 + i}, {"rounds": 5}]})
			ui.menus.champion_tab = "record"
			ui.menus.show_champions("base:champ_veyra")
			ui.menus._scroll_to(ui.menus.detail_scroll, ui.screen_root.find_child("ChampionTabBody", true, false))
		"relic_picker", "level_rewards":
			for rid in ["base:relic_whetstone", "base:relic_ember_coal", "base:relic_sturdy_boots", "base:relic_old_tome"]:
				ui.progression.grant_relic(rid)
			ui.progression.add_xp("base:champ_veyra", 6000)
			ui.progression.equip_relic("base:champ_veyra", 0, "base:relic_ember_coal")
			ui.menus.champion_tab = "relics" if scenario == "relic_picker" else "rewards"
			ui.menus.show_champions("base:champ_veyra")
			if scenario == "relic_picker":
				ui.menus._on_relic_slot("base:champ_veyra", 1)
		"roster":
			ui.progression.add_xp("base:champ_ysolde", 1200)
			ui.menus.show_champions("base:champ_ysolde")
		"astra_roster":
			ui.menus.show_champions("astra_torment:champ_torment_king")
		"astra_stars":
			ui.menus.show_constellation("astra_torment:champ_torment_king")
		"oren_roster":
			ui.menus.show_champions("base:champ_oren")
		"astra_battle":
			ui.show_sandbox()
			ui.sandbox_ui.config["player"]["deck"] = "astra_elight:deck"
			ui.sandbox_ui.config["enemy"]["deck"] = "astra_torment:deck"
			ui.sandbox_ui.config["player"]["hand"] = ["astra_elight:elight_aurelian", "astra_elight:elight_arbiter", "astra_elight:elight_divine_blessing", "base:oren"]
			ui.sandbox_ui.config["player"]["board"] = ["astra_elight:elight_herald", "astra_elight:elight_cathedral"]
			ui.sandbox_ui.config["enemy"]["board"] = ["astra_torment:torment_king", "astra_torment:torment_warden", "base:brisa"]
			ui.sandbox_ui.config["player"]["gems"] = 6
			ui.sandbox_ui.start()
			ui._on_confirm_mulligan()
			ui.show_state = false
			ui._refresh()
		"hover":
			screenshot_setup("astra_battle")
			ui._hover_shot()
		"roster2":
			ui.progression.add_xp("base:champ_velzhar", 1200)
			ui.menus.show_champions("base:champ_velzhar")
		"roster_stars":
			ui.progression.add_currency("fragments:base:champ_tamsin", 200)
			ui.progression.add_currency("star_crystals", 3)
			for n in ["s1", "s2", "s3"]:
				ui.progression.unlock_node("base:const_tamsin", n)
			ui.menus.show_constellation("base:champ_tamsin")
		"adventures":
			ui.menus.show_adventures()
		"cards":
			ui._clear_screen()
			var flow = HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 18)
			flow.add_theme_constant_override("v_separation", 18)
			ui.screen_root.add_child(flow)
			for id in ["base:veyra", "base:recruit", "base:bolt", "base:oath_plate", "base:war_drum", "base:frost_colossus", "base:sable", "base:troll"]:
				if ui.db.cards.has(id):
					ui._card_widget(flow, ui._card_info(id), "playable" if id == "base:bolt" else "none", Vector2(170, 240), false, func(): pass, "")
			for id in ["base:troll", "base:shieldbearer"]:
				ui._card_widget(flow, ui._card_info(id), "none", Vector2(112, 150), true, func(): pass, "")
			ui._card_widget(flow, {"back": true}, "none", Vector2(112, 150), true, func(): pass, "")
		"cards2":
			ui._clear_screen()
			var flow2 = HFlowContainer.new()
			flow2.add_theme_constant_override("h_separation", 18)
			flow2.add_theme_constant_override("v_separation", 18)
			ui.screen_root.add_child(flow2)
			for id in ["base:kaito_4", "base:varek", "base:gorm", "base:sorvane", "base:specimen_v_3", "base:grask_3", "base:velzhar",
					"base:legion_soldier", "base:morsel", "base:lab_drone", "base:rift_touch", "base:feast"]:
				ui._card_widget(flow2, ui._card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"adventures2":
			ui.profile["adventures"]["won"] = 2
			ui.profile["adventures"]["completed"] = {"base:adv_ashen_road": 1}
			ui.menus.show_adventures()
		"adventure_pick":
			ui.menus.show_adventure_champions("base:adv_frostmere")
		"menu_exit":
			ui.menus.show_menu()
			if scenario == "menu_exit":
				ui.menus.open_exit_confirm()
		"run_viewer", "run_viewer_powers", "run_viewer_champion", "run_viewer_items":
			screenshot_setup("map")
			# a run some way in: a few powers and relics, and an item on a card
			var pw = ui.db.powers.keys().filter(func(id): return ui.db.powers[id].get("universal", false))
			pw.sort()
			ui.run.state["powers"] += pw.slice(0, 6)
			var rl = ui.db.relics.keys()
			rl.sort()
			ui.run.state["relics"] += rl.slice(0, 2)
			var it = ui.db.items.keys()
			it.sort()
			for iid in it:
				var with = ui.db.with_item(ui.run.state["deck"][1], iid)
				if with != "":
					ui.run.state["deck"][1] = with
					break
			ui.show_run()
			ui.open_run_viewer("deck" if scenario == "run_viewer" else scenario.trim_prefix("run_viewer_"))
		"adventure_setup", "setup_journey", "setup_champion", "setup_adventure_tab", "setup_options":   # the page after picking a champion (src/ui/adventure_setup.gd)
			ui.saves.delete_run(ui.PROFILE)
			var tabs = {"adventure_setup": "relics", "setup_journey": "adventure",
				"setup_champion": "champion", "setup_adventure_tab": "relics", "setup_options": "options"}
			ui.menus.adventure_setup().open("base:adv_ashen_road", "", "base:champ_veyra", "", [], "champions", tabs[scenario])
			if scenario == "setup_adventure_tab":
				ui.menus.setup.set_tab("adventure")
		"setup_adventures", "setup_nightmares":   # the paged picture choice on its adventure pages
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.adventure_setup().open("base:adv_ashen_road", "", "base:champ_veyra", "", [], "champions", "adventure")
			ui.menus.setup.picker.jump("nightmares" if scenario == "setup_nightmares" else "adventures")
		"journey_pick":
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.show_champion_first()
		"setup_champion_first":   # champion first: the setup page with the next Journey leg chosen
			ui.saves.delete_run(ui.PROFILE)
			ui.menus.adventure_setup().open_champion("base:champ_veyra")
		"cards3":
			ui._clear_screen()
			var flow4 = HFlowContainer.new()
			flow4.add_theme_constant_override("h_separation", 18)
			flow4.add_theme_constant_override("v_separation", 18)
			ui.screen_root.add_child(flow4)
			for id in ["base:hessa", "base:mirela", "base:lio", "base:rhoswen", "base:tova", "base:skarn",
					"base:hessa_2", "base:mirela_2", "base:lio_2", "base:rhoswen_2", "base:tova_2", "base:skarn_2"]:
				ui._card_widget(flow4, ui._card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"library":
			ui.show_cards()
		"library_units", "library_spells", "library_equipment", "library_landmarks":   # one kind, as astralab's Cards page
			if ui.cards_ui == null:
				ui.cards_ui = load(Main.CARDS_SCREEN).new(ui)
			ui.cards_ui.filters["kinds"] = [{"library_units": "unit", "library_spells": "spell", "library_equipment": "equipment", "library_landmarks": "landmark"}[scenario]]
			ui.show_cards()
		"tutorials":
			ui.profile["tutorials"] = {"summoning": true}
			ui.menus.show_tutorials()
		"tutorial_battle":
			ui.start_tutorial("summoning")
			ui.tutorial.press_continue(ui.game)
			ui._refresh()
		"simulation", "simulation_all", "simulation_cards", "simulation_live":
			ui.menus.battles_tab = "sim"
			ui.menus.show_battles()
			var sc = ui.menus.sim_screen
			sc.sides[0] = {"deck": "base:starter_oren", "level": "hard", "style": "aggressive"}
			sc.sides[1] = {"deck": "base:starter_brisa", "level": "normal", "style": "midrange"}
			sc.games = 30 if scenario == "simulation" else 4
			if scenario == "simulation_all":
				sc.view = "all"
			if scenario == "simulation_live":
				sc.games = 200
				sc.run()
				return
			sc.sim = sc.build()
			sc.sim.run_all()
			sc.results_tab = "cards" if scenario == "simulation_cards" else "results"
			ui.menus.show_battles()
		"history", "replay":
			ui.ai_token += 1
			if ui.history.matches.size() < 4:
				var pace = ui.playback_speed()
				ui.profile["settings"]["enemy_pace"] = "instant"
				var bot = Main.AIPlayer.new("aggressive", "normal")
				var games = [["base:starter_oren", "base:starter_brisa", false], ["base:starter_veyra", "base:starter_kael", false],
					["base:starter_hessa", "base:starter_oren", true], ["base:starter_brisa", "base:starter_corvin", false]]
				for i in range(games.size()):
					ui.start_config({"name": "%s vs %s" % [ui.db.decks[games[i][0]]["name"], ui.db.decks[games[i][1]]["name"]], "player": {"deck": games[i][0]},
						"enemy": {"deck": games[i][1], "personality": "midrange", "ai_level": "normal"}, "hotseat": games[i][2], "source": "local"}, 40 + i)
					var guard = 0
					while ui.game.phase != "over" and guard < 3000:
						guard += 1
						var p = ui.game.priority if ui.game.phase != "mulligan" else (0 if not ui.game.players[0]["mulligan_done"] else 1)
						if ui.ai_enabled and p == ui.FOE:
							break
						ui._do(bot.choose(ui.game, p))
				ui.profile["settings"]["enemy_pace"] = pace
				ui.save_profile()
			if scenario == "history":
				ui.show_history()
			else:
				ui.watch_match(ui.history.matches[1])
				ui.ai_token += 1
				for i in range(int(ui.replay_queue.size() * 0.6)):
					ui.game.apply(ui.replay_queue.pop_front())
				ui._refresh()
		"puzzles":
			ui.show_puzzles()
		"puzzle_battle":
			var list = Main.Puzzles.available(ui.db)
			if not list.is_empty():
				ui.start_puzzle(list[0]["id"])
		"deckbuilder", "deckbuilder_edit":
			ui.show_cards()
			ui.cards_ui.set_tab("decks")
			var d = ui.cards_ui.decks
			if scenario == "deckbuilder" and d.my_deck_ids().size() < 3:
				for src in ["base:starter_oren", "base:starter_brisa", "base:starter_veyra"]:
					d.copy_deck(src)
					d.save()
				d.close_editor()
			if scenario == "deckbuilder_edit":
				d.copy_deck("base:starter_oren")
				d.rules.deck["name"] = "Ashmask Tempo"
				d.refresh()
		"local":
			ui.menus.battles_tab = "local"
			ui.menus.show_battles()
			ui.menus.local.decks = ["base:starter_oren", "astra_elight:deck"]
			ui.menus.show_battles()
		"local_message":   # Play local under a message of two lines (the longest the game shows there)
			ui.menus.battles_tab = "local"
			ui.message = "Imported the save. Your old save is kept as a backup in the import_backups folder, and Undo last import puts it back. This device keeps its own display, sound, accessibility, controls and update settings, as before."
			ui.menus.show_battles()
		"intro":
			ui.menus.show_battles()
			ui.menus.local.decks = ["base:starter_oren", "astra_elight:deck"]
			ui.menus.local.random_seed = false
			ui.menus.local.start()
		"library_board_frames":   # astralab's Board frames switch: each unit's board tile under its card
			ui.show_cards()
			ui.cards_ui.filters["kinds"] = ["unit"]
			ui.cards_ui.set_board_frames(true)
		"library_regions":   # the library grouped by region: crest headers and region chips with crests
			if ui.cards_ui == null:
				ui.cards_ui = load(Main.CARDS_SCREEN).new(ui)
			ui.cards_ui.filters["kinds"] = ["champion"]
			ui.cards_ui.group_by = "region"
			ui.show_cards()
		"library_detail":
			ui.show_cards()
			ui.cards_ui.filters["kinds"] = ["champion"]
			ui.cards_ui.group_by = "region"
			ui.cards_ui.open("base:oren")
		"frames":
			ui._clear_screen()
			var flow5 = HFlowContainer.new()
			flow5.add_theme_constant_override("h_separation", 18)
			flow5.add_theme_constant_override("v_separation", 18)
			ui.screen_root.add_child(flow5)
			var picks = {}
			for id in ui.db.content_card_ids():
				var c = ui.db.cards[id]
				var k = "champion" if c.get("champion", false) else c["type"]
				if c.get("token", false) or picks.get(k, []).size() >= (2 if k != "spell" else 3):
					continue
				if not picks.has(k):
					picks[k] = []
				picks[k].append(id)
			for k in ["spell", "unit", "champion", "landmark", "equipment"]:
				for id in picks.get(k, []):
					ui._card_widget(flow5, ui._card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"idris_roster", "sefa_roster":
			var cid = "base:champ_idris" if scenario == "idris_roster" else "base:champ_sefa"
			ui.progression.add_xp(cid, 1200)
			ui.menus.show_champions(cid)
		"roster3":
			ui.progression.add_xp("base:champ_mirela", 1200)
			ui.menus.show_champions("base:champ_mirela")
		"studio_overview", "studio_overview_pick":
			ui.packs_root = "user://shot_packs"
			ui.reload_content()
			ui.open_studio()
			if scenario == "studio_overview_pick":
				ui.studio.overview.pick("keyword", "overwhelm")
		"studio_stars", "studio_map":
			ui.packs_root = "user://shot_packs"
			ui.reload_content()
			ui.show_studio()
			if scenario == "studio_stars":
				ui.studio.select_kind("constellations")
				ui.studio.selected = "base:const_veyra"
				ui.studio.on_duplicate()
				ui.studio.graph_node = "s3"
			else:
				ui.studio.select_kind("adventures")
				ui.studio.selected = "base:adv_ashen_road"
				ui.studio.on_duplicate()
				ui.studio.graph_node = "d1"
			ui.studio.show()
		"settings":
			ui.menus.show_settings()
		"power_settings":   # Settings > Power with the power dials on Custom (one dial moved off its preset)
			ui.profile["settings"]["power_preset"] = Main.PowerDials.BALANCED_PRESET
			Main.PowerDials.set_dial(ui.db, ui.profile["settings"], "base:dial_stars", "strong")
			ui.menus.show_settings()
			ui.menus.settings_screen.open_advanced("power")
		"studio_champion":   # a bundled champion in the editor: the preview column holds its card, forms and story
			ui.packs_root = "user://shot_packs"
			ui.reload_content()
			ui.show_studio()
			ui.studio.select_kind("champions")
			ui.studio.selected = "astra_rev:champ_vaeth"
			ui.studio.show()
		"studio_rewards":
			ui.packs_root = "user://shot_packs"
			ui.reload_content()
			ui.show_studio()
			ui.studio.select_kind("economy")
			ui.studio.selected = "base:economy_normal"
			ui.studio.on_duplicate()
			ui.studio.show()
		"studio_items":
			ui.packs_root = "user://shot_packs"
			ui.reload_content()
			ui.show_studio()
			ui.studio.select_kind("items")
			ui.studio.selected = "base:item_ember_heart"
			ui.studio.on_duplicate()
			ui.studio.show()
		"cards_items":
			ui._clear_screen()
			var flow3 = HFlowContainer.new()
			flow3.add_theme_constant_override("h_separation", 18)
			ui.screen_root.add_child(flow3)
			var a = ui.db.with_item(ui.db.with_item("base:recruit", "base:item_whetstone"), "base:item_swift_greaves")
			var b2 = ui.db.with_item(ui.db.with_item("base:veyra", "base:item_champions_crest"), "base:item_heros_mantle")
			for id in [a, b2, ui.db.with_item("base:bolt", "base:item_echo_rune"), ui.db.with_item("base:pyre", "base:item_quick_gears")]:
				ui._card_widget(flow3, ui._card_info(id), "none", Vector2(170, 240), false, func(): pass, "")
		"studio", "studio_rules":
			ui.packs_root = "user://shot_packs"
			ui.reload_content()
			ui.show_studio()
			if scenario == "studio":
				ui.studio.kind = "cards"
				ui.studio.selected = "base:frost_colossus"
				ui.studio.on_duplicate()
			else:
				ui.studio.select_kind("powers")
				ui.studio.on_new()
				ui.studio.working["name"] = "Crimson Resolve"
				ui.studio.working["abilities"] = [{"trigger": "ally_survives_damage", "conditions": [{"type": "damage_is_noncombat"}],
					"effects": [{"op": "buff", "target": "event_unit", "power": 2, "health": 2},
					{"op": "drain", "target": "enemy_nexus", "amount": 3}]}]
				ui.studio.commit()
		"packs":
			ui.packs_root = "user://shot_packs_mgr"
			var pm = Main.PackManager.new(ui.packs_root)
			for id in pm.pack_ids():
				pm.delete_pack(id)
			var wolf = ui.db.cards["base:recruit"].duplicate(true)
			wolf["id"] = "frost_tales:wolf"
			wolf["name"] = "Rime Wolf"
			var bundles = [
				{"id": "frost_tales", "manifest": {"name": "Frost Tales", "version": "1.2.0", "description": "A winter expansion: new followers and a balance pass."},
					"content": {"cards": [wolf]}, "overrides": {"cards": [{"id": "base:recruit", "power": 3}]}},
				{"id": "boss_rush", "manifest": {"name": "Boss Rush Tweaks", "version": "0.3.0", "dependencies": ["base", "frost_tales"],
					"description": "Harder bosses. Needs Frost Tales."}, "content": {}, "overrides": {"cards": [{"id": "base:recruit", "power": 4}]}}]
			for b in bundles:
				b["format"] = "poc-pack"
				var path = "user://shot_exports/%s.json" % b["id"]
				DirAccess.make_dir_recursive_absolute(path.get_base_dir())
				var f = FileAccess.open(path, FileAccess.WRITE)
				f.store_string(JSON.stringify(b))
				f.close()
				pm.import_pack(path)
			pm.backup("frost_tales")
			ui.reload_content()
			ui.show_packs()
			ui.packs_ui.note = "Installed pack boss_rush."
			ui.packs_ui.show()
		"constellation":
			ui.saves.delete_run(ui.PROFILE)
			ui.progression.add_currency("fragments:base:champ_veyra", 120)
			ui.progression.add_currency("star_crystals", 3)
			ui.progression.add_currency("gemstones", 100)
			for n in ["s1", "s2", "s3", "b_blessing"]:
				ui.progression.unlock_node("base:const_veyra", n)
			ui.menus.show_constellation("base:champ_veyra")
		"star_set", "star_set_first", "star_set_run", "star_set_showroom", "star_set_map", "star_set_new", "star_set_start":   # the spare star sets (src/ui/star_set_picker.gd)
			star_set_shot(scenario)
		"constellation_locked":   # a champion not yet unlocked, a later star picked: the price wraps and the reason shows
			ui.saves.delete_run(ui.PROFILE)
			ui.profile["sandbox"] = false
			ui.profile.get("settings", {})["all_stars"] = false
			ui.profile.get("constellations", {}).erase(ui.progression.active_constellation("expansion1:champ_annis"))
			for k in ["stardust", "gemstones", "wild_fragments", "star_crystals", "nova_crystals", "fragments:expansion1:champ_annis"]:
				ui.progression.add_currency(k, 1234 - ui.progression.currency(k))
			ui.menus.star_selected["expansion1:champ_annis"] = "s4"
			ui.menus.show_constellation("expansion1:champ_annis")
		"map_crown", "boss_phase", "boss_phase_late", "boss_falls":
			ui.saves.delete_run(ui.PROFILE)
			ui.profile["sandbox"] = true
			ui.start_adventure("base:adv_crown_of_ash", "base:starter_veyra", 42)
			if scenario in ["boss_phase", "boss_phase_late", "boss_falls"]:
				# The stop just before the final boss (the road is longer since tools/adventure_length.py).
				var before = ui.run.adventure()["nodes"].filter(func(n): return n["next"].has("k1") and not n.has("secret"))[0]["id"]
				ui.run.state["position"] = before
				ui.run.state["completed"] = ["a1", "b1", "c1", "d1", "e1", "f1", "g1", "h1", "i1", "j1", before]
				ui.run.enter("k1")
				ui.show_run()
				ui._on_confirm_mulligan()
				if scenario == "boss_phase":
					fx_demo_step(30)
				if scenario == "boss_falls":   # one attack from beating it, with some of its army still standing
					for p in range(2):
						for id in ["base:recruit", "base:troll", "base:recruit"] if p == ui.FOE else ["base:recruit", "base:veyra", "base:gorebull"]:
							ui.game.summon(p, id)
					ui.game.events.clear()
					ui.game.priority = ui.ME
					ui.game.players[ui.ME]["attack_token"] = true
					ui.fx_seen = ui.game.fx.size()
					ui._refresh()
		"support_pick", "revive":
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 42)
			ui.run.state["revives"] = 1
			ui.run.state["rerolls"] = 2
			ui.run.enter("a1")
			if scenario == "revive":
				ui.run.finish_combat(1, 0)
			else:
				ui.run.finish_combat(0, 15)
				ui.run.choose_reward(-1)
				ui.run.enter("b3")
			ui.show_run()
		"draft", "double_pick":
			ui.profile["adventures"]["won"] = 3
			ui.clock_override = 1796342400
			ui.saves.delete_run(ui.PROFILE)
			if scenario == "draft":
				ui.start_mode("base:mode_draft", "base:champ_mirela", 9)
				for i in range(7):
					ui.run.draft_pick(i % 3)
				ui.show_run()
			else:
				ui.menus.show_adventure_champions("", "base:mode_double", "base:champ_hessa")
		"modes", "random_map", "quick_map":
			ui.profile["adventures"]["won"] = 3
			ui.clock_override = 1796342400
			if scenario == "modes":
				ui.modes.record("base:mode_endless")["best"] = {"floor": 4, "won": false, "battles": 11, "champion": "base:champ_orla"}
				ui.modes.record("base:mode_endless")["played"] = 3
				ui.menus.show_modes()
			else:
				ui.saves.delete_run(ui.PROFILE)
				ui.start_mode("base:mode_quick" if scenario == "quick_map" else "base:mode_weekly", "base:champ_veyra", 5)
		"treasure_vault":   # Collection > Treasures with a few won (UI pass 52)
			for id in ui.progression.all_treasures().slice(0, 6):
				ui.progression.add_to_treasury(id)
			ui.menus.show_treasures()
		"weekly_cache":   # part way up the tiers, with last week's cache sealed and waiting
			var v = ui.vault()
			v.refresh(ui.local_now())
			v.state()["points"] = 150
			v.state()["sealed"] = [{"week": "w2969", "points": 230, "tier": 4}]
			ui.save_profile()
			ui.menus.show_cache()
		"cosmetics", "cosmetics_battle", "cosmetics_pets":
			ui.profile["goals"]["achievements"] = ["base:q_a_first", "base:q_a_ten", "base:q_a_strikes250", "base:q_a_b100", "base:q_a_nm1"]
			ui.goals = Main.Goals.new(ui.db, ui.profile, ui.progression)
			if scenario == "cosmetics_pets":   # the Pets page (src/ui/pets_screen.gd) with a few adopted
				ui.equip_cosmetic("pet_cinder")
				ui.profile["currencies"]["pet_treats"] = 400
				for id in ["pet_pip", "pet_nimbus", "pet_comet", "pet_solenne"]:
					ui.cosmetics().adopt(id)
				ui.menus.show_pets()
			elif scenario == "cosmetics":
				ui.equip_cosmetic("back_ember")
				ui.menus.show_cosmetics()
			else:
				ui.equip_cosmetic("back_frost")
				ui.equip_cosmetic("board_ember")
				ui.equip_cosmetic("nexus_ember")
				ui.equip_cosmetic("pet_cinder")
				ui.start_game("base:enc_hours", 7)
				ui.game.apply({"type": "mulligan", "player": ui.ME, "indices": []})
				ui._advance()
		"share_win", "share_win_other":   # the victory picture's panel, in the layout's own shape and in the other one
			_story_run("run_story_long")
			var p = load("res://src/ui/share_win.gd").open_run(ui, ui.run.state)
			if scenario == "share_win_other":
				p.show_shape("wide" if p.shape == "tall" else "tall")
		"run_story", "run_story_lost", "run_story_long", "run_story_history":
			_story_run(scenario)
		"run_recap", "run_history":
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 317)
			var picks = ui.db.powers.keys().filter(func(id): return ui.db.powers[id].get("rarity", "") != "").slice(0, 4)
			ui.run.state["powers"] = picks
			Main.RunRecap.add_battle(ui.run.state, {"name": "Roadside Ambush", "type": "normal", "won": true, "rounds": 5, "dealt": 22, "taken": 4, "best_hit": 7, "cards": 11, "kills": 6, "levelups": 1, "plays": {"base:spark": 3}})
			Main.RunRecap.add_battle(ui.run.state, {"name": "The Ashen Warlord", "type": "boss", "won": true, "rounds": 8, "dealt": 30, "taken": 9, "best_hit": 12, "cards": 15, "kills": 8, "levelups": 1, "plays": {"base:spark": 2, "base:recruit": 1}})
			ui.run.state["stats"]["wins"] = 2
			ui.run.state["status"] = "won"
			ui.run.state["xp"] = 600
			ui.show_run()
			if scenario == "run_history":
				ui.end_run()
				ui.menus.battles_tab = "runs"
				ui.menus.show_battles()
				ui.menus.run_history_screen.toggle(int(ui.run_history.runs[0]["time"]))
		"quests":
			ui.profile["goals"] = {}
			ui.goals = Main.Goals.new(ui.db, ui.profile, ui.progression)
			ui.clock_override = 1796342400
			ui.goals.refresh(ui.local_now())
			var fake = {"status": "won", "adventure": "base:adv_ashen_road", "champion_id": "base:champ_veyra", "completed": ["a1", "c2", "f1"],
				"stats": {"wins": 5, "gold_earned": 90, "cards_added": 3, "items_added": 1, "powers_gained": 2}, "supports": ["base:champ_orla"], "relics_found": []}
			for i in range(3):
				ui.goals.record_run(fake, 3, ui.local_now())
			ui.goals.claim(ui.goals.active("daily")[0]) if ui.goals.can_claim(ui.goals.active("daily")[0]) else null
			ui.menus.show_quests()
		"quests_features":   # the Features achievements of a player with some of everything done
			ui.profile["goals"] = {}
			ui.profile["unlock_ladder"] = "on"
			ui.profile["adventures"]["won"] = 6
			ui.goals = Main.Goals.new(ui.db, ui.profile, ui.progression)
			ui.goals.record_event({"giants_felled": 1, "ultimates": 34, "night_wins": 5, "rivals_beaten": 1, "cards_fused": 3, "trials_won": 2, "last_stands_won": 1}, ui.local_now())
			ui.menus._on_achievement_group("features")
		"relic_builds":
			for rid in ["base:relic_whetstone", "base:relic_ember_coal", "base:relic_sturdy_boots"]:
				ui.progression.grant_relic(rid)
			ui.progression.add_xp("base:champ_veyra", 6000)
			ui.profile["relic_builds"] = {}
			ui.progression.equip_relic("base:champ_veyra", 0, "base:relic_whetstone")
			ui.progression.equip_relic("base:champ_veyra", 1, "base:relic_sturdy_boots")
			ui.progression.save_relic_build("base:champ_veyra", "Sturdy")
			ui.progression.equip_relic("base:champ_veyra", 1, "base:relic_ember_coal")
			ui.progression.save_relic_build("base:champ_veyra", "Burn")
			ui.menus.champion_tab = "relics"
			ui.menus.show_champions("base:champ_veyra")
		"map", "reward", "shop", "event", "adventure_combat", "enemy_intent", "run_intro", "item_reward", "support_reward", "support_hover", "midboss_reward", "adventure_end", "xp_results", "fuse_page", "fuse_pick", "fuse_moment", "fused_battle", "power_reward", "relic_reward", "healer_stop", "trader_stop":
			ui.saves.delete_run(ui.PROFILE)
			ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
			if scenario == "map":
				return
			ui.run.enter("boon0")   # the opening power
			ui.run.choose_reward(0)
			if scenario in ["adventure_combat", "enemy_intent", "run_intro", "fused_battle"]:
				var fused = []
				if scenario == "fused_battle":   # cards fused at the camp, in hand and on the board
					for pair in [["base:shieldbearer", "base:bolt"], ["beyond:holo_streamer", "base:hedgerow_archer"], ["base:wraith_lord", "base:brute"],
							["base:iron_edge", "base:spark"], ["base:bolt", "beyond:wind_shear"], ["base:veyra", "base:shroud_reaper"]]:
						fused.append(ui.db.Fusion.fuse(ui.db, pair[0], pair[1]))
					fused.erase("")
				ui.run.enter("a1")
				ui.show_run()
				if scenario != "run_intro":
					ui._on_confirm_mulligan()
				if scenario == "fused_battle":
					ui.game.players[ui.ME]["hand"] = fused.duplicate()
					ui.game.players[ui.ME]["mana"] = 10
					for id in fused.slice(0, 3) + fused.slice(-1):
						ui.game.summon(ui.ME, id)
					ui.game.events.clear()
					ui._refresh()
				if scenario == "enemy_intent":   # a boss's warnings: a Round Start power from round 3 and a half-health phase
					ui.game.players[ui.FOE]["powers"] += ["base:boss_rime_matron", "base:boss_brass_foreman"]
					ui.game.round_num = 2
					ui._refresh()
				return
			ui.run.state["gold"] = 80
			ui.run.enter("a1")
			ui.run.finish_combat(0, 15)
			if scenario == "adventure_end" or scenario == "xp_results":   # the results screen after a won run
				ui.run.state["status"] = "won"
				ui.run.state["xp"] = 1400
				ui.run.state["champion_id"] = "base:champ_veyra"
				ui.run.state["relics_found"] = ["base:relic_old_tome"]
				ui.run.state["xp_seen"] = scenario == "adventure_end"   # the summary page, or the experience page before it
			elif scenario == "event":
				ui.run.choose_reward(0)
				ui.run.enter("ally0")
				ui.run.choose_reward(-1)
				ui.run.enter("b2")
			elif scenario == "support_reward" or scenario == "support_hover":
				ui.run.choose_reward(0)
				ui.run.enter("ally0")
				if scenario == "support_hover":   # hover the first support card of the first panel
					ui.profile["settings"]["effects"] = "off"
					ui.show_run()
					var cards = []
					for n in ui.screen_root.find_children("*", "Button", true, false):
						if n is Main.CardWidget and str(n.info.get("id", "")).contains("@"):
							cards.append(n)
					if not cards.is_empty():
						cards[0].mouse_entered.emit()
					return
			elif scenario == "midboss_reward":
				ui.run.choose_reward(0)
				ui.run.enter("ally0")
				ui.run.choose_reward(0)
				ui.run.state["status"] = "map"
				ui.run.state["position"] = "d1"
				ui.run.enter("mid1")
				ui.run.finish_combat(0, 15)
			elif scenario in ["fuse_page", "fuse_pick", "fuse_moment"]:   # the camp's Fuse page: a full deck, and two cards on the forge
				ui.run.choose_reward(0)
				for n in ui.run.adventure()["nodes"]:
					if n["type"] == "healer":
						ui.run.state["node"] = n["id"]
						break
				ui.run.state["status"] = "healer"
				ui.show_run()
				ui.adventure_ui._stops_part().show_fuse()
				if scenario != "fuse_page":
					var page = ui.adventure_ui._stops_part().fuse_page
					var bases = page.entries.map(func(e): return e["base"])
					var units = bases.filter(func(b): return ui.db.cards[b]["type"] == "unit" and not ui.db.cards[b].get("champion", false))
					var spells = bases.filter(func(b): return ui.db.cards[b]["type"] == "spell")
					page._on_card(units[0])
					for b in spells + units.slice(1):
						if page.why_dim(b) == "":
							page._on_card(b)
							break
					if scenario == "fuse_moment":   # FUSE pressed: the two cards meet
						for i in range(3):
							await ui.get_tree().process_frame
						page._on_fuse()
				return
			elif scenario == "healer_stop" or scenario == "trader_stop":   # the first healer or trader of the adventure
				ui.run.choose_reward(0)
				var kind = scenario.get_slice("_", 0)
				for n in ui.run.adventure()["nodes"]:
					if n["type"] == kind:
						ui.run.state["node"] = n["id"]
						ui.run.state["status"] = kind
						if kind == "trader":
							ui.run.state["offer"] = ui.run.wayfarers().open_trader(n)
						break
			elif scenario == "power_reward" or scenario == "relic_reward":
				ui.run.choose_reward(0)
				ui.run.state["status"] = "map"
				ui.run._grant({"choose": scenario.get_slice("_", 0), "count": 3})
			elif scenario == "item_reward":
				ui.run.choose_reward(0)
				ui.run.state["node"] = "e2"
				ui.run._grant({"choose": "item"})
			elif scenario == "shop":
				ui.run.choose_reward(0)
				ui.run.state["position"] = "c1"
				ui.run.state["completed"] = ["a1", "b1", "c1"]
				ui.run.enter("d1")
			ui.show_run()

# The blow that would end the battle for you ("last_stand" scenarios): the enemy's hit, then the engine settles.
func land_fatal_blow():
	ui.game.damage_nexus(ui.ME, 9)
	ui.game._check_winner()
	ui.game._settle()

# Wild monsters (src/engine/monster.gd): on the map, in a stop's preview, on the versus page and on the table: on its
# way, here with both sides hunting it, beside your attack (three or six fights), and fallen to you. `monster=<id>`
# picks which.
func _monster_shot(scenario):
	var which = "yeti"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("monster="):
			which = a.substr(8)
	var live = ui.monsters_live
	ui.monsters_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_frostmere", "base:starter_veyra", 300)
	ui.monsters_live = live
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	var open = ui.run.available_nodes().filter(func(o): return ui.run.node(o)["type"] in ["encounter", "elite"])
	ui.run.node(open[0])["enemy"]["monster"] = which
	if scenario in ["monster_map", "monster_preview"]:
		ui.show_run()
		if scenario == "monster_preview":
			ui.adventure_ui.open_stop_preview(open[0])
		return
	ui.run.enter(open[0])
	if scenario == "monster_vs":
		ui.start_run_battle()
		return
	ui.show_run()
	ui._on_confirm_mulligan()
	var g = ui.game
	if is_instance_valid(ui.intro_node):
		ui.intro_node.queue_free()
	if scenario != "monster_coming":
		g.round_num = 3
		g.monster["state"] = "here"
	var mine = ["base:recruit", "base:veyra", "base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	for p in [ui.ME, ui.FOE]:
		while g.players[p]["board"].size() < (6 if scenario == "monster_six" else 3):
			var u = g.summon(p, "base:recruit" if p == ui.FOE else mine[g.players[p]["board"].size()])
			if u == null:
				break
		for u in g.players[p]["board"]:
			u["ready"] = true
	g.fx.clear()
	g.events.clear()
	g.phase = "main"
	g.priority = ui.ME
	g.stack = []
	g.players[ui.ME]["attack_token"] = true
	g.players[ui.FOE]["attack_token"] = false
	if scenario in ["monster_hunt", "monster_attack", "monster_six"]:
		g.monster["hunters"] = [true, scenario == "monster_hunt"]
		g.monster["hp"] = max(2, int(g.monster["max"]) - 3)
		g.monster["hurt"] = [3, 0]
	ui.fx_before = {}
	if scenario == "monster_taken":
		g.monster["hunters"] = [true, false]
		g.damage_nexus(ui.FOE, int(g.monster["hp"]), true, ui.ME)
		g.fx.clear()
		g.events.clear()
	elif scenario in ["monster_attack", "monster_six"]:
		ui._on_select_all()
	ui._refresh()

# A living battlefield with fire, ice and flood on the table: open lanes, an attack being lined up, a full one, or
# your blocks.
func _ground_table(scenario):
	var g = ui.game
	if is_instance_valid(ui.intro_node):
		ui.intro_node.queue_free()
	g.field = Battlefield.config("broken_elements")
	g.field["cracked"] = [0, 0, 0]
	g.round_num = 4
	g.field["lanes"] = Battlefield.ground_at(g.field, 4)
	var mine = ["base:recruit", "base:veyra", "base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	for p in [ui.ME, ui.FOE]:
		var want = 6 if scenario == "ground_full" else 3
		while g.players[p]["board"].size() < want:
			var u = g.summon(p, "base:recruit" if p == ui.FOE else mine[g.players[p]["board"].size()])
			if u == null:
				break
		for u in g.players[p]["board"]:
			u["ready"] = true
	g.fx.clear()
	g.phase = "main"
	g.priority = ui.ME
	g.stack = []
	g.players[ui.ME]["attack_token"] = scenario != "ground_block"
	g.players[ui.FOE]["attack_token"] = scenario == "ground_block"
	ui.fx_before = {}
	if scenario == "ground_block":
		var list = []
		for u in g.players[ui.FOE]["board"]:
			list.append({"attacker": u["uid"], "challenge": -1})
		g.priority = ui.FOE
		g.apply({"type": "attack", "player": ui.FOE, "attackers": list})
		ui.blocks[g.attacks[1]["attacker"]] = g.players[ui.ME]["board"][0]["uid"]
	elif scenario != "ground_battle":
		ui._on_select_all()
	ui._refresh()

# A finished run with a whole road behind it, for the end page's story (src/ui/story_page.gd): the adventure's own
# stops, foes and cards, with made-up numbers. _long: a late run with a big deck and many battles; _history: the same
# story opened in Battles > Runs.
func _story_run(scenario: String):
	var RunStory = Main.RunStory
	ui.saves.delete_run(ui.PROFILE)
	ui.run_history.clear()
	var champ = "base:champ_veyra"
	ui.start_adventure("base:adv_frostmere" if scenario == "run_story_long" else "base:adv_ashen_road", champ, 317)
	var st = ui.run.state
	var lost = scenario == "run_story_lost"
	var stops = ui.run.adventure()["nodes"].filter(func(n): return n.get("type", "") in ["encounter", "elite", "boss"] and not n.has("secret"))
	var finals = stops.filter(func(n): return n["type"] == "boss")
	stops = stops.slice(0, 26 if scenario == "run_story_long" else 9)
	stops.erase(finals[-1])
	stops.append(finals[-1])
	var mine = st["deck"].map(func(id): return ui.db.base_of(id))
	var health = [20, 20, 17, 12, 15, 9, 16, 19, 6, 14]
	for i in range(stops.size()):
		var n = stops[i]
		var foe = n.get("enemy", {})
		var cards = Array(foe["cards"]) if foe.has("cards") else ui.db.deck_list(str(foe.get("deck", ""))) if ui.db.decks.has(str(foe.get("deck", ""))) else []
		var last = i == stops.size() - 1
		var units = cards.map(func(id): return ui.db.base_of(id)).filter(func(id): return ui.db.cards.has(id) and ui.db.cards[id].get("type", "") == "unit")
		units.sort_custom(func(a, b): return [1 if ui.db.cards[a].get("champion", false) else 0, int(ui.db.cards[a]["cost"])] > [1 if ui.db.cards[b].get("champion", false) else 0, int(ui.db.cards[b]["cost"])])
		var left = 0 if lost and last else health[i % health.size()]
		var hurt = left < 17
		Main.RunRecap.add_battle(st, {"name": n["name"], "type": {"encounter": "normal"}.get(n["type"], n["type"]), "won": not (lost and last), "rounds": 4 + (i * 3) % 6,
			"dealt": 20 + i * 5, "taken": 20 - left if hurt else 0, "best_hit": 6 + i, "cards": 12, "spells": 3, "kills": 5 + i % 4, "levelups": 1 if i % 2 == 0 else 0,
			"plays": {mine[0]: 1, mine[3]: 2, mine[6]: 1}, "hit": {"dmg": 6 + i, "from": "card:" + mine[(i * 3) % mine.size()], "round": 4 + i % 3}, "left": left, "max": 24, "low": max(0, left - (i % 3) * 2) if hurt else -1, "foe_left": 5 if lost and last else 0, "foe_max": 40,
			"foe": units[0] if not units.is_empty() else "", "how": "nexus", "breaks": 2 if last and not lost else 0, "ults": 1 if i == 4 else 0, "ult": "Red Tide", "ult_card": "base:open_vein",
			"form": str(ui.db.cards[mine[0]].get("level_up", {}).get("into", "")) if i % 2 == 0 else "",
			"turn": {"round": 4 + i % 3, "dmg": 9 + i * 3, "kills": i % 4, "levels": 0, "ultimates": 0, "breaks": 0, "cards": [mine[3], mine[7], mine[10]], "form": "", "score": 10.0 + i * 3}})
		if i == 1:
			ui.run._add_support("base:champ_orla", 2)
		if i == 2:
			var great = ui.db.powers.keys().filter(func(id): return ui.db.powers[id].get("rarity", "") == "legendary" and ui.db.powers[id].get("universal", false))
			ui.run._add_power(great[3])
		if i == 3:
			RunStory.note(st, "golden")
		if i == 5:
			RunStory.note(st, "trial")
	for id in ui.db.cards.keys().filter(func(c): return ui.db.cards[c].get("reward_pool", false)).slice(0, 24 if scenario == "run_story_long" else 6):
		ui.run._add_card(id)
	st["stats"]["wins"] = stops.size() - (1 if lost else 0)
	st["play_ms"] = 3100000
	st["status"] = "lost" if lost else "won"
	st["xp"] = 340 if lost else 1400
	ui.show_run()
	if scenario == "run_story_history":
		ui.end_run()
		ui.menus.battles_tab = "runs"
		ui.menus.show_battles()
		ui.menus.run_history_screen.toggle(int(ui.run_history.runs[0]["time"]))

# Walks the run to where it can enter a night stop of `type` and gives that stop ("" when this road has none).
func _walk_to_night(type) -> String:
	var DayNight = load("res://src/adventure/day_night.gd")
	var run = ui.run
	for step in range(40):
		var open = run.available_nodes()
		if open.is_empty():
			break
		for id in open:
			if str(run.node(id)["type"]) == type and DayNight.is_night(run, run.node(id)):
				return id
		run.state["completed"].append(open[0])
		run.state["position"] = open[0]
	return ""

# Battles with a mission (src/adventure/missions.gd): every open stop gets one, the battle is shown some rounds in.
func _mission_shot(what: String):
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_frostmere", "base:starter_veyra", 304)
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.set_missions(true)
	ui.run.state["map_nodes"] = ui.run.adventure()["nodes"].duplicate(true)
	var kinds = ["escort", "gate", "ritual", "hold"]
	var intro = what == "intro"
	if intro:
		what = "hold"
	for i in range(ui.run.available_nodes().size()):
		ui.run.node(ui.run.available_nodes()[i])["enemy"]["mission"] = what if kinds.has(what) else kinds[i % 4]
	var stop = ui.run.available_nodes()[0]
	if not kinds.has(what):
		ui.show_run()
		if what == "preview":
			ui.adventure_ui.open_stop_preview(stop)
		return
	ui.run.enter(stop)
	ui.show_run()
	if intro:
		return
	if ui.intro_node != null and is_instance_valid(ui.intro_node):   # (the shot skips the VS intro)
		ui.intro_node.queue_free()
		ui.intro_node = null
	ui._on_confirm_mulligan()
	var g = ui.game
	for i in range(3):
		g.summon(0, "base:recruit")
	for i in range(2):
		g.summon(1, "base:recruit")
	g.round_num = 4
	g.mission["count"] = 3
	if what == "escort":
		g.mission["hp"] = ceili(g.mission["max_hp"] * 0.7)
	g.fx.clear()
	ui.fx_seen = 0
	ui._refresh()

# The Encroaching Dark a few weeks in: three places held at three depths, one reached for, two freed.
func dark_shot(scenario):
	var Dark = Main.EncroachingDark
	ui.dark_live = true
	ui.progression.add_xp("base:champ_veyra", 2500)
	ui.profile["last_champion"] = "base:champ_veyra"
	ui.profile["adventures"]["won"] = 30
	ui.saves.delete_run(ui.PROFILE)
	var pool = Dark.data()["curses"]
	ui.profile["dark"] = {"chapter": 1, "runs": 20, "tick": 1, "next": "crimson_reach", "seed": 7, "broken": 5 if scenario == "dark_heart" else 2,
		"hearts": 0, "rest": 0, "warded": {}, "news": [], "held": {"frostmere": {"wins": 2, "age": 4, "curses": [pool[0], pool[1]], "since": 4},
		"gearhaven": {"wins": 1, "age": 2, "curses": [pool[2], pool[3]], "since": 9}, "hollowfen": {"wins": 0, "age": 0, "curses": [pool[4], pool[5]], "since": 17}},
		"freed": {"saltspire": {"times": 2, "rank": 2, "until": 30}, "starweald": {"times": 1, "rank": 1, "until": 18}}}
	var s = ui.profile["dark"]
	var world = ui.menus.world_map()
	match scenario:
		"dark_story":
			s["news"] = [{"t": "fell", "place": "hollowfen"}]
		"dark_dawn":
			s["news"] = [{"t": "freed", "place": "saltspire", "rank": 1}]
		"dark_run", "dark_battle", "dark_end":
			var aid = ui.db.adventures.keys().filter(func(a): return Dark.WorldMaps.place_of(a, ui.db.adventures[a])["place"] == "frostmere" and not ui.db.adventures[a].get("nightmare", false))
			ui.start_adventure(aid[0], "base:champ_veyra", 5)
			if scenario == "dark_battle":
				ui.run.enter(ui.run.available_nodes()[0])
				while ui.run.state["status"] == "reward":
					ui.run.choose_reward(0)
				ui.run.enter(ui.run.available_nodes()[0])
				ui.show_run()
			elif scenario == "dark_end":
				ui.run.state["status"] = "won"
				ui.show_run()
			return
		"dark_night_map", "dark_night_battle":   # a night on a road the Dark holds (src/adventure/day_night.gd)
			var live = ui.night_live
			ui.night_live = true
			for n in range(5, 60):
				ui.saves.delete_run(ui.PROFILE)
				ui.start_adventure("base:adv_frostmere", "base:champ_veyra", n)
				var stop = _walk_to_night("encounter")
				if stop != "":
					if scenario == "dark_night_battle":
						ui.run.enter(stop)
					ui.show_run()
					if scenario == "dark_night_battle":
						ui._on_confirm_mulligan()
					break
			ui.night_live = live
			return
	world.open("base:champ_veyra")
	match scenario:
		"dark_place", "dark_next", "dark_freed_place":
			world.open_place({"dark_place": "frostmere", "dark_next": "crimson_reach", "dark_freed_place": "saltspire"}[scenario])
		"dark_all", "dark_heart":
			world.open_place("~dark")

# Expeditions: two parties out, one back, stories and keepsakes brought home.
func trips_shot(scenario):
	var Trips = Main.Expeditions
	ui.profile.erase("expeditions")
	var now = 1766400000
	ui.clock_override = now
	var i = 0
	for id in ui.db.champions:
		i += 1
		if ui.progression.is_unlocked(id):
			ui.progression.add_xp(id, 300 * (i % 17))
	var page = ui.menus.expeditions()
	if scenario == "trips_new":
		page.open()
		return
	Trips.board(ui.db, ui.profile, now)
	var s = Trips.state(ui.profile)
	s["seed"] = 5
	for n in range(14):   # stories already told
		var m = Trips.board(ui.db, ui.profile, now)[n % 5]
		Trips.send(ui.progression, ui.profile, m["id"], Trips.best_party(ui.progression, ui.profile, m), now - 200000)
		Trips.collect(ui.progression, ui.profile, s["away"][0], now)
	var ages = [3, 30, 1]
	for n in range(3):
		var m = Trips.board(ui.db, ui.profile, now)[n]
		m["length"] = "long" if n != 1 else "medium"
		Trips.send(ui.progression, ui.profile, m["id"], Trips.best_party(ui.progression, ui.profile, m), now - ages[n] * Trips.HOUR)
	if scenario != "trips_story":
		s["away"].pop_back()
	page.open()
	match scenario:
		"trips_mission":
			page.choose_mission(int(s["board"][1]["id"]))
		"trips_pick":
			page.choose_mission(int(s["board"][1]["id"]))
			page.pick_for(0)
		"trips_story":
			var a = Trips.waiting(ui.profile, now)[0]
			a["roll"] = 99
			page.tell(a)
		"trips_stories":
			page.show("stories")
		"trips_keepsakes":
			page.show("keepsakes")

# The stronghold: half built, never seen, a room just built, everything built.
# Star sets: the panel on a spare set, on the champion's own, while a run is under way, and a spare set in play.
func star_set_shot(scenario):
	var champ = "base:champ_veyra"
	var own = "base:const_veyra"
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["constellations"] = {}
	if scenario in ["star_set_new", "star_set_start"]:   # a champion nobody has lit a star of yet, whose best set isn't the one it starts with
		var guide = load("res://src/content/star_set_guide.gd")
		champ = "base:champ_orla"
		load("res://src/content/champion_ratings.gd").data()["champions"][champ]["start"] = {"set": 2, "won": {"1": 46, "2": 58, "3": 41}}
		ui.menus.champion_tab = "showroom"
		ui.menus.show_champions(champ)
		if scenario == "star_set_start":
			load("res://src/ui/star_set_picker.gd").open(ui.menus, champ, func(): pass, ui.progression.active_constellation(champ) + "_set%d" % int(guide.start(champ)["set"]))
		return
	ui.progression.add_currency("fragments:" + champ, 400)
	ui.progression.add_currency("star_crystals", 20)
	for n in ["s1", "s2", "s3", "b_blessing"]:
		ui.progression.unlock_node(own, n)
	ui.progression.set_active_constellation(champ, own if scenario in ["star_set", "star_set_first"] else own + "_set2")
	if scenario == "star_set_run":
		ui.start_adventure("base:adv_crown_of_ash" if ui.progression.why_adventure_locked("base:adv_crown_of_ash") == "" else ui.db.adventures.keys()[0], champ, 42)
	ui.menus.champion_tab = "showroom"
	if scenario == "star_set_showroom":
		ui.menus.show_champions(champ)
		return
	ui.menus.show_constellation(champ)
	if scenario != "star_set_map":
		load("res://src/ui/star_set_picker.gd").open(ui.menus, champ, func(): pass, own if scenario == "star_set_first" else own + "_set2")

func keep_shot(scenario):
	ui.clock_override = 1766400000
	ui.profile.erase("stronghold")
	var page = ui.menus.stronghold()
	if scenario == "keep_story":
		page.open()
		return
	var s = Main.Stronghold.open_state(ui.profile)
	s["seen"] = true
	s["stone"] = 0 if scenario == "keep_new" else 64
	s["rooms"] = {} if scenario == "keep_new" else {"forge": 3, "library": 1, "war_room": 0} if scenario != "keep_grand" else {"forge": 5, "library": 5, "war_room": 5}
	page.open()
	if scenario == "keep_built":
		page.show("war_room")
		page.build()

# The Field Guide (all open, a new player's) and the explanation cards over the page they are about.
func intro_shot(scenario):
	ui.profile.erase("intro")
	ui.profile["unlock_ladder"] = "on" if scenario == "field_guide_new" else "old"
	ui.profile["adventures"]["won"] = 9
	match scenario:
		"field_guide", "field_guide_new":
			ui.profile["adventures"]["won"] = 3
			ui.profile["adventures"]["lost"] = 1
			ui.menus.show_field_guide()
		"feature_card_forge":
			ui.menus.show_forge()
			ui.feature_cards().open("forge")
		"feature_card_modes":
			ui.menus.show_modes()
			ui.feature_cards().open("heists")
		_:
			ui.start_adventure("base:adv_undercity", "base:champ_veyra", 4)
			ui.feature_cards().open({"feature_card": "day_night", "feature_card_battle": "heroics", "feature_card_camp": "ground", "feature_card_monster": "monsters"}[scenario])

# The tour after an update: its first and last page over the home screen, the notice for the pages left, and the Guide's
# list. The pages of the version to come when there are any, else the last version's.
func whats_new_shot(scenario):
	var Tours = Main.Tours
	ui.saves.delete_run(ui.PROFILE)
	var next = Tours.tour(Tours.NEXT)["pages"]
	var pages = next if not next.is_empty() else Tours.tour(Tours.versions(ui.VERSION)[0])["pages"]
	if scenario == "whats_new_guide":
		ui.profile["unlock_ladder"] = "old"
		ui.menus.show_field_guide()
		return
	if scenario == "whats_new_notice":
		var kept = Main.Updater.state_path
		Main.Updater.state_path = "user://shot_update_state.json"
		Tours.keep({"from": "0.1", "page": 1, "later": true})
		ui.profile["tutorial_prompted"] = true
		ui.whats_new_live = true
		ui.menus.show_menu()
		ui.whats_new_live = null
		Main.Updater.state_path = kept
		return
	if scenario == "whats_new_long":   # the longest words tools/whats_new.py lets a page have
		pages = pages.duplicate(true)
		pages[0].merge({"title": "Remember champions measured wonders", "try": "SEE THE STRONGEST ONES !!", "text": "Every champion now carries letters and ratings wherever champions are measured, whatever happens elsewhere. Sometimes sentences become somewhat longer than anybody wanted, and everything must still fit in here."}, true)
	ui.menus.show_menu()
	ui.whats_new().open(pages, pages.size() - 1 if scenario == "whats_new_last" else 0, "WHAT'S NEW IN THIS VERSION", true)

# Champions who talk (src/ui/battle_talk.gd): banter_allies and banter_foes (two who know each other meet on the table),
# banter_boss (the boss opens, your champion answers), banter_taunt (your champion has just fallen).
func _banter_shot(scenario):
	screenshot_setup("boss_lines")
	var g = ui.game
	ui.run.state["champion_id"] = "base:champ_veyra"
	ui.run.state["banter"] = {}
	ui.boss_said = {} if scenario == "banter_boss" else {"intro": true}
	ui.boss_bubble = {}
	ui.hero_bubble = {}
	if scenario == "banter_boss":
		ui._refresh()
		return
	var pair = ["base:champ_veyra", "base:champ_grask"]
	var there = str(ui.db.champions[pair[1]]["card"])
	var foe = scenario == "banter_foes"
	for i in range(3):   # a table with something on it
		g.summon(ui.ME, "base:recruit")
		g.summon(ui.FOE, "base:recruit")
	var other = g.summon(ui.FOE if foe else ui.ME, there)
	ui._refresh()
	if scenario == "banter_taunt":
		g.players[ui.ME]["board"].erase(other)
		ui._refresh()
		return
	g.summon(ui.ME, str(ui.db.champions[pair[0]]["card"]))
	g.fx.append({"t": "play", "p": ui.ME, "card": str(ui.db.champions[pair[0]]["card"]), "type": "unit"})
	ui._refresh()

# Two final bosses to choose from (src/adventure/boss_choice.gd): boss_choice_map (the last stop, both faces),
# boss_choice (the page when you stand before them), boss_choice_far (looked at from further back), boss_choice_details
# (one of them), boss_choice_duel (a road rival bars the way), boss_choice_long (long words), boss_choice_end (results).
# `road=<adventure id>` and `seed=<n>` pick another road.
func _boss_choice_shot(scenario):
	var road = "base:adv_crown_of_ash" if scenario in ["boss_choice_long", "boss_choice_duel"] else "base:adv_ashen_road"
	var seed_value = 21
	for a in OS.get_cmdline_user_args():
		if a.begins_with("road="):
			road = a.substr(5)
		elif a.begins_with("seed="):
			seed_value = int(a.substr(5))
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["adventures"]["won"] = 30
	ui.boss_choice_live = true
	ui.heroics_live = true
	ui.rival_live = scenario == "boss_choice_duel"
	if ui.rival_live:
		ui.profile.erase("road_extras")
	ui.start_adventure(road, "base:champ_veyra", seed_value)
	var run = ui.run
	var at = run.state["boss_choice"]["at"]
	if scenario == "boss_choice_duel":
		run.set_rival(true)
	if scenario != "boss_choice_far":
		for n in run.adventure()["nodes"]:
			if (n.get("next", []) as Array).has(at) and not n.has("secret"):
				run.state["position"] = n["id"]
				run.state["completed"] = [n["id"]]
	run.state["status"] = "map"
	if scenario == "boss_choice_end":
		run.state["boss_choice"]["other"]["prize"] = "teaching"
		load("res://src/adventure/boss_choice.gd").pick(run, 1)
		run.enter(at)
		run.finish_combat(0, 20)
		while run.state["status"] == "reward":
			run.choose_reward(0)
		ui.show_run()
		return
	ui.show_run()
	if scenario == "boss_choice_map":
		return
	ui.get_tree().create_timer(0.3).timeout.connect(func():   # once the map has settled in its window
		ui.adventure_ui.open_stop_preview(at)
		if scenario == "boss_choice_details":
			ui.adventure_ui.stop_preview.find_child("BossDetails1", true, false).pressed.emit())

# The quick length of an adventure (src/adventure/short_road.gd): the choice on the world map's panel, in the setup
# page's footer (quick_setup_prestige: beside the prestige tiers) and under the pictures, and a quick road's map.
func _quick_length(scenario):
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["quick_length"] = true
	ui.profile["adventures"]["won"] = 30
	ui.profile["prestige"] = {"base:champ_veyra": {"tier": 4, "lit": []}} if scenario == "quick_setup_prestige" else {}
	match scenario:
		"quick_panel":
			ui.menus.world_map().open("base:champ_veyra")
			ui.menus.world_map().open_place("crimson_reach")
		"quick_map":
			ui.start_adventure("base:adv_crown_of_ash" if ui.progression.why_adventure_locked("base:adv_crown_of_ash") == "" else "base:adv_ashen_road",
				"base:champ_veyra", 42, "", [], 0, true)
		_:
			ui.menus.adventure_setup().open("base:adv_ashen_road", "", "base:champ_veyra", "", [], "champions", "adventure" if scenario == "quick_pictures" else "relics")

# A reward page as it turns over (src/ui/reward_reveal.gd): a common, a rare, an epic and, where there is one, a
# legendary choice of that kind; "common": three plain cards; "cache": the relics of an opened Weekly Cache.
func _reveal_shot(kind):
	var by = {}
	var table = {"card": ui.db.cards, "common": ui.db.cards, "power": ui.db.powers, "relic": ui.db.relics, "cache": ui.db.relics, "item": ui.db.items, "upgrade": ui.db.items}.get(kind, {})
	for id in table:
		var e = table[id]
		var r = str(e.get("rarity", "common"))
		if e.get("weight", 1) == 0 or "^" in str(id) or (table == ui.db.cards and not e.get("reward_pool", false)) or (kind == "power" and not e.get("universal", false)) \
				or (kind in ["item", "upgrade"] and ui.db.with_item("base:shieldbearer", id) == ""):
			continue
		by[r] = by.get(r, []) + [id]
	var options = []
	for r in ["common", "legendary", "rare", "epic"]:
		if by.has(r):
			options.append(by[r][0])
	if kind == "common":
		options = by["common"].slice(0, 3)
	elif kind == "champion":
		options = ["base:champ_orla", "base:champ_kael", "base:champ_nerra"]
	elif kind == "loot":
		options = ui.db.cards.keys().filter(func(id): return ui.db.cards[id].get("loot", false)).slice(0, 3)
	elif kind in ["item", "upgrade"]:
		options = options.slice(0, 3).map(func(id): return {"item": id, "card": "base:shieldbearer"})
	if kind == "cache":
		ui.vault().state()["pending"] = [options]
		ui.menus.show_cache()
		ui.menus.cache_screen._just_opened = true
		ui.menus.show_cache()
		ui.menus.cache_screen._just_opened = false
		return
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
	ui.run.enter("boon0")
	ui.run.state["status"] = "reward"
	ui.run.state["offer"] = {"kind": "card" if kind == "common" else kind, "options": options}
	ui.show_run()

# A profile with a fair roster, and the two who travel in the pair_ scenarios.
func _pair_ready() -> Array:
	var pair = ["base:champ_veyra", "base:champ_grask"]
	ui.profile["adventures"]["won"] = 60
	for id in pair:
		ui.progression.add_xp(id, 9000)
	return pair

# Plays the battle to its end on the engine and shows it once (redrawing the table after every move ran out of memory).
func _play_out(lost := false):
	var bot2 = Main.AIPlayer.new("aggressive")
	var foe_bot = Main.AIPlayer.new("defensive")
	var n = 0
	while n < 4000 and ui.game.phase != "over":
		n += 1
		var who = ui.game.priority
		if ui.game.phase == "mulligan":
			who = ui.ME if not ui.game.players[ui.ME]["mulligan_done"] else ui.FOE
		ui.game.apply(bot2.choose(ui.game, ui.ME) if who == ui.ME else foe_bot.choose(ui.game, ui.FOE))
	if lost:   # the same battle, lost
		ui.game.winner = ui.FOE
		ui.game.players[ui.ME]["nexus"] = 0
		ui.game.players[ui.FOE]["nexus"] = 9
	ui._reset_animation_memory()
	ui.fx_before = {}
	ui._refresh()
	if ui.result_banner != null:
		if ui.result_banner.has_meta("tween"):
			ui.result_banner.get_meta("tween").kill()
		ui.result_banner.modulate.a = 1.0
		ui.result_banner.scale = Vector2.ONE
		ui.result_banner.arrive(1.0)
