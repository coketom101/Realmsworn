extends "res://tests/suite.gd"
# Enemy intent (src/ui/enemy_intent.gd): the INTENT chip and the boss phase mark warn about enemy powers before they fire.
const EnemyIntent = preload("res://src/ui/enemy_intent.gd")

func _foe_game(powers):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler}, "enemy": {"cards": filler, "powers": powers}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _ids(list) -> Array:
	return list.map(func(e): return e["id"])

func test_round_condition_is_read_one_round_on():
	var g = _foe_game(["base:boss_rime_matron"])   # its Round Start power needs round 3 or later
	g.round_num = 1
	check(not _ids(EnemyIntent.next_round(g, 1)).has("base:boss_rime_matron"), "round 1: not yet warned (round 2 is too early)")
	g.round_num = 2
	var next = EnemyIntent.next_round(g, 1)
	check(_ids(next).has("base:boss_rime_matron"), "round 2: warned for round 3")
	check(not next.is_empty() and not next[0]["may"], "a round-only condition is a sure warning")
	check(g.round_num == 2, "reading the intent changes nothing in the battle")
	var s = EnemyIntent.summary(g, 1)
	check(EnemyIntent.chip_text(s).begins_with("NEXT ROUND: "), "the chip names the next round's power")
	check(EnemyIntent.describe(s).contains("At the start of next round:"), "the hover text has the heading")
	check(EnemyIntent.summary(g, 0).is_empty(), "your own side has nothing to warn about")
	completed = true

func test_used_up_once_a_game_power_drops_out():
	var g = _foe_game(["base:boss_ninefold_herald"])   # round 3 or later, once a game
	g.round_num = 2
	check(_ids(EnemyIntent.next_round(g, 1)).has("base:boss_ninefold_herald"), "warned before it has gone off")
	var abilities = db.ability_source("base:boss_ninefold_herald")["abilities"]
	for i in range(abilities.size()):
		g.players[1]["uses"]["base:boss_ninefold_herald:%d" % i] = {"round": 0, "game": 1}
	check(not _ids(EnemyIntent.next_round(g, 1)).has("base:boss_ninefold_herald"), "not warned once it is used up")
	completed = true

func test_phase_mark_until_half_health():
	var g = _foe_game(["base:boss_brass_foreman"])   # a nexus_half phase power
	var ph = EnemyIntent.phase(g, 1)
	check(not ph.is_empty() and int(ph["at"]) == int(g.players[1]["max_nexus"]) / 2, "the phase is marked at half the enemy's Nexus")
	g.damage_nexus(1, int(g.players[1]["nexus"]) - int(g.players[1]["max_nexus"]) / 2)
	check(EnemyIntent.phase(g, 1).is_empty(), "no mark once the phase has gone off")
	completed = true

func test_battle_bar_chip_and_orb_mark():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	ui.game.players[1]["powers"] = ["base:boss_rime_matron", "base:boss_brass_foreman"]
	ui.game.round_num = 2
	ui._refresh()
	var chip = ui.screen_root.find_child("IntentChip", true, false)
	check(chip != null and chip.text.contains("NEXT ROUND"), "the battle bar shows the intent chip")
	check(chip != null and chip.tooltip_text.contains("Nexus falls to"), "its hover lists the phase too")
	var orb = ui.nexus_widgets[ui.FOE]
	check(orb != null and orb.phase_at == int(ui.game.players[1]["max_nexus"]) / 2, "the enemy Nexus carries the phase mark")
	check(ui.nexus_widgets[ui.ME].phase_at == -1, "your Nexus has none")
	ui.free()
	completed = true
