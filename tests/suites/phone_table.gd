extends "res://tests/suite.gd"
# Bigger cards on phones (2026-12-25, Thomas): how the phone boards share out their height (src/ui/phone_table.gd). The
# real fit is checked by tools/battle_fit_check.gd -- 2400 1080 touch phone (and 1080 2400, 1920 1080, 1080 1920).
const PhoneTable = preload("res://src/ui/phone_table.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const SIDE = {"enemy_hand": 18, "back": 106, "lane": 104}
const TALL = {"enemy_hand": 18, "back": 150, "lane": 200}

func total(p, upright) -> float:
	return p["enemy_hand"] + p["foe_back"] + p["foe_lane"] + p["my_lane"] + p["my_back"] + (PhoneTable.HAND.y * (p["hand"] - 1.0) if upright else p["strip"])

func test_the_bands_always_add_up():
	for upright in [false, true]:
		var base = TALL if upright else SIDE
		var want = base["enemy_hand"] + 2.0 * (base["back"] + base["lane"]) + (0.0 if upright else float(PhoneTable.STRIP))
		for spare in ([0.0] if upright else [0.0, 40.0, 120.0]):
			for fight in [false, true]:
				for n in [0, 1, 4, 6]:
					for more in [{}, {"foe_empty": true}, {"my_empty": true}, {"foe_empty": true, "my_empty": true}, {"shared": true}, {"giant": true}]:
						var state = {"fight": fight, "cards": n, "room": 560.0 if upright else 880.0, "hand_widest": 150.0}
						state.merge(more)
						var p = PhoneTable.plan(base, upright, state, spare)
						if abs(total(p, upright) - want - spare) > 2.0:
							check(false, "upright %s, %s, spare %d: %.1f instead of %.1f" % [upright, state, spare, total(p, upright), want + spare])
						for band in ["foe_back", "foe_lane", "my_lane", "my_back"]:
							if p[band] < 20:
								check(false, "%s is only %d high: %s" % [band, p[band], state])
	check(true, "every plan keeps the table's height")
	completed = true

func test_no_fight_gives_the_empty_lanes_to_the_cards():
	var p = PhoneTable.plan(SIDE, false, {"cards": 3, "room": 880.0, "hand_widest": 150.0})
	check(p["folded"] and p["my_lane"] < SIDE["lane"] and p["foe_lane"] < p["my_lane"], "the lanes fold, yours stays the wider one")
	check(p["my_back"] >= SIDE["back"] + 10 and p["my_back"] == p["foe_back"], "both back rows grow alike: %d" % p["my_back"])
	check(p["hand"] > 1.0 and p["strip"] >= PhoneTable.HAND.y - PhoneTable.HAND_FOOT, "your hand shows whole, and bigger")
	check(PhoneTable.plan(SIDE, false, {"cards": 3, "hand_widest": 90.0})["hand"] == 1.0, "a crowded hand keeps its size, so its names stay in view")
	check(PhoneTable.plan(SIDE, false, {"shared": true})["my_lane"] >= PhoneTable.SHARED_LANE, "a wild monster keeps room in the lanes")
	check(PhoneTable.plan(SIDE, false, {"giant": true})["enemy_hand"] == 18, "a giant's plates keep the enemy's hand strip")
	completed = true

func test_a_fight_gives_an_empty_row_to_the_lanes():
	var both = PhoneTable.plan(SIDE, false, {"fight": true})
	var mine = PhoneTable.plan(SIDE, false, {"fight": true, "my_empty": true})
	check(both["my_lane"] >= SIDE["lane"] and mine["my_lane"] > both["my_lane"], "the lanes open wider when your row stands empty: %d, %d" % [both["my_lane"], mine["my_lane"]])
	check(mine["my_back"] == PhoneTable.EMPTY_BACK, "which leaves a place to drag a unit home to")
	check(both["my_back"] == SIDE["back"] and both["foe_back"] == SIDE["back"], "rows with units in them keep their height")
	check(PhoneTable.plan(SIDE, false, {"fight": true}, 120.0)["strip"] >= PhoneTable.HAND.y - PhoneTable.HAND_FOOT, "a taller screen shows the hand whole in a fight")
	completed = true

func test_crowded_rows_get_narrower_not_wider_than_the_table():
	var size = PhoneTable.card(136, PhoneTable.BACK_SHAPE)
	check(PhoneTable.row_card(size, 3, 880.0) == size, "three units stand at full size")
	for room in [560.0, 880.0]:
		for n in range(1, 7):
			var c = PhoneTable.row_card(size, n, room)
			check(n * c.x <= room and c.y <= size.y and c.y <= c.x * PhoneTable.TALLEST + 1.0, "%d in %d: %s" % [n, room, c])
	completed = true

func test_the_board_uses_the_plan():
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 7)
	ui.ai_enabled = false
	ui._on_confirm_mulligan()
	if ui.game.phase == "mulligan":
		ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})
	for i in range(2):
		ui.game.summon(ui.ME, "base:brute")["ready"] = true
	ui.game.players[ui.ME]["attack_token"] = true
	ui.game.priority = ui.ME
	ui._refresh()
	var quiet = ui.BANDS.duplicate()
	check(quiet["my_back"] > ui.PHONE_TABLE["back"] and ui.board_card_size(2).y > ui.PHONE_TABLE["board_card"].y, "units are bigger than the plain table's: %s" % [ui.board_card_size(2)])
	ui._on_select_all()
	ui._refresh()
	check(ui.BANDS["my_lane"] > quiet["my_lane"] and ui.BANDS["my_back"] < quiet["my_back"], "lined up to attack, the lanes open: %s" % [ui.BANDS])
	ui.profile["settings"]["ui_layout"] = "pc"
	ui.apply_settings()
	ui._refresh()
	check(ui.BACK_H == ui.PC_TABLE["back"] and ui.hand_scale == 1.0 and ui.BANDS["my_lane"] == ui.LANE_H, "the PC table is as it was")
	ui.profile["settings"].erase("ui_layout")
	TouchInput.base_height = 800
	UITheme.upright = false
	ui.free()
	completed = true
