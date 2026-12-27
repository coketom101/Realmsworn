extends "res://tests/suite.gd"
# Power dials (Thomas, 2026-12-09; src/engine/power_dials.gd, content/base/power_dials.json): one power setting per
# part of the game, from Balanced to Power Fantasy (exactly the game as it played before) and beyond.
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

func _frozen(preset):
	return PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset}))

func test_dial_data_is_complete():
	var dials = PowerDials.dials(db)
	check(dials.size() == 6, "six dials: %d" % dials.size())
	for d in dials:
		var ids = {}
		for st in PowerDials.steps(d):
			check(not ids.has(st["id"]), "%s: step ids are unique" % d["id"])
			ids[st["id"]] = true
			check(str(st.get("name", "")) != "", "%s %s has a name" % [d["id"], st["id"]])
		check(ids.size() >= 7, "%s has at least seven steps" % d["id"])
	var presets = PowerDials.presets(db)
	check(presets.size() >= 4 and presets[0]["id"] == PowerDials.BALANCED_PRESET, "Balanced comes first among the presets")
	for pre in presets:
		for did in pre["preset"]:
			check(PowerDials.step(db.power_dials[did], pre["preset"][did]) != null, "%s names a real step of %s" % [pre["id"], did])
	completed = true

# The Power Fantasy preset is exactly the old default: the Story level with Weaker enemies.
func test_power_fantasy_preset_is_the_old_default():
	var fz = _frozen(PowerDials.DEFAULT_PRESET)
	var growth = {"unit_stats": 1.37, "champion_stats": 1.21, "effects": 1.13, "nexus": 1.4}
	var old_me = PowerFantasy.side(db, "base:power_story", "player")
	var new_me = PowerDials.side(fz, "player")
	var old_foe = PowerFantasy.side(db, "base:power_story", "enemy", {}, PowerFantasy.with_strength(growth, 0.85))
	var new_foe = PowerDials.side(fz, "enemy", {}, growth)
	for k in PowerFantasy.NUMBERS:
		check(old_me[k] == new_me[k], "player %s: %s vs %s" % [k, old_me[k], new_me[k]])
		check(old_foe[k] == new_foe[k], "enemy %s: %s vs %s" % [k, old_foe[k], new_foe[k]])
	check(old_me["level_up"] == new_me["level_up"] and old_me["keyword_rules"] == new_me["keyword_rules"], "level-up payoff and keyword rules")
	check(old_foe["level_up"] == new_foe["level_up"] and old_foe["keyword_rules"] == new_foe["keyword_rules"], "enemy extras")
	for kind in ["card", "star", "power", "relic", "item"]:
		check(new_me["by"][kind] == old_me["effects"] * old_me["power_effects"], "%s effects as before: %s" % [kind, new_me["by"][kind]])
	check(not new_me.has("stats_by"), "item stats scale with the card, as before")
	completed = true

func test_heroic_and_mythic_presets_match_their_old_levels():
	for pair in [["base:preset_heroic", "base:power_heroic"], ["base:preset_mythic", "base:power_mythic"]]:
		var fz = _frozen(pair[0])
		var old_me = PowerFantasy.side(db, pair[1], "player")
		var new_me = PowerDials.side(fz, "player")
		var old_foe = PowerFantasy.side(db, pair[1], "enemy", {}, PowerFantasy.with_strength({}, 0.85))
		var new_foe = PowerDials.side(fz, "enemy")
		for k in ["unit_stats", "champion_stats", "effects", "nexus", "level_up_needed"]:
			check(is_equal_approx(old_me[k], new_me[k]), "%s player %s" % [pair[0], k])
			check(is_equal_approx(old_foe[k], new_foe[k]), "%s enemy %s" % [pair[0], k])
		check(absf(new_me["by"]["star"] - old_me["effects"] * old_me["power_effects"]) < 0.001, "%s star powers" % pair[0])
		check(old_me["level_up"] == new_me["level_up"] and old_me["keyword_rules"] == new_me["keyword_rules"], "%s level-ups and keyword rules" % pair[0])
	completed = true

func _deck(id):
	return db.deck_list(id)

func _play_out(g):
	var bot = AIPlayer.new("midrange")
	var steps = 0
	while g.phase != "over" and steps < 3000 and g.error == "":
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.apply(bot.choose(g, p)):
			break

# A whole AI battle with stars, a relic and card items plays move for move the same under the old Story level
# (with Weaker enemies) and the Power Fantasy preset.
func test_power_fantasy_battle_plays_exactly_as_before():
	var stars = ["base:star_veyra_1", "base:star_veyra_2", "base:star_veyra_3", "base:star_veyra_4", "base:star_veyra_5", "base:star_veyra_6", "base:relic_whetstone"]
	var items = [{"card": "base:veyra", "item": "base:sig_veyra"}, {"card": "base:recruit", "item": "base:item_whetstone"}]
	for seed_value in [3, 11]:
		var cfg = {"rules": Combat.RULES, "player": {"cards": _deck("base:starter_veyra"), "powers": stars, "items": items, "nexus": 20},
			"enemy": {"cards": _deck("base:deck_kael"), "nexus": 120, "power_mult": {"unit_stats": 1.3, "effects": 1.2}}}   # thick, so that a strong Veyra has to play a whole battle
		var a = Combat.new(db, seed_value)
		var old_cfg = cfg.duplicate(true)
		old_cfg["power_fantasy"] = "base:power_story"
		old_cfg["enemy_strength"] = 0.85
		a.setup(old_cfg)
		_play_out(a)
		var b = Combat.new(db, seed_value)
		var new_cfg = cfg.duplicate(true)
		new_cfg["power_fantasy"] = "base:power_story"   # ignored: the dials win
		new_cfg["enemy_strength"] = 0.5                 # ignored: the enemy dial carries its own strength
		new_cfg["power_dials"] = _frozen(PowerDials.DEFAULT_PRESET)
		b.setup(new_cfg)
		_play_out(b)
		check(a.error == "" and b.error == "", "both battles ran: %s %s" % [a.error, b.error])
		check(a.history.size() > 20, "seed %d: a whole battle (%d moves)" % [seed_value, a.history.size()])
		check(a.history == b.history, "seed %d: the same moves (%d vs %d)" % [seed_value, a.history.size(), b.history.size()])
		check(a.players[0]["nexus"] == b.players[0]["nexus"] and a.players[1]["nexus"] == b.players[1]["nexus"] and a.round_num == b.round_num,
			"seed %d: the same end (round %d, Nexus %d/%d)" % [seed_value, a.round_num, a.players[0]["nexus"], a.players[1]["nexus"]])
	completed = true

func _game(preset, powers = []):
	var g = Combat.new(db, 5)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "power_dials": _frozen(preset), "player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	return g

func test_balanced_scales_each_source_on_its_own():
	var pf = _game(PowerDials.DEFAULT_PRESET)
	var bal = _game(PowerDials.BALANCED_PRESET)
	check(db.power_kind("base:star_veyra_1") == "star", "a star power is a star")
	check(db.power_kind("base:relic_whetstone") == "relic", "a relic is a relic")
	check(db.power_kind("base:star_veyra_1^2") == "star", "a prestige tier of a star is still a star")
	check(db.item_kind("base:sig_veyra") == "star", "the signature 5-star item belongs to the stars")
	check(db.item_kind("base:item_whetstone") == "item", "a card item is an item")
	var ctxs = {"card": {}, "star": {"power": "base:star_veyra_1"}, "relic": {"power": "base:relic_whetstone"}, "item": {"item": "base:item_whetstone"}}
	for kind in ctxs:
		check(bal.effect_source(ctxs[kind]) == kind, "%s source found" % kind)
		check(pf.effect_amount(0, 10, ctxs[kind]) == 13, "Power Fantasy %s: 10 -> 13 (x1.25)" % kind)
	check(bal.effect_amount(0, 10, ctxs["card"]) == 10, "Balanced cards: as printed")
	check(bal.effect_amount(0, 10, ctxs["star"]) == 6, "Balanced stars: x0.6")
	check(bal.effect_amount(0, 10, ctxs["relic"]) == 6, "Balanced relics: x0.6")
	check(bal.effect_amount(0, 10, ctxs["item"]) == 6, "Balanced items: x0.6")
	check(bal.players[0]["nexus"] == 26 and pf.players[0]["nexus"] == 30, "Nexus: x1.3 at Balanced (phase 5), x1.5 at Power Fantasy")
	check(bal.players[1]["nexus"] == 20 and pf.players[1]["nexus"] == 16, "enemy Nexus: printed at Balanced, x0.8 at Power Fantasy")
	completed = true

func test_balanced_item_stats_and_champions():
	var id = db.with_item("base:recruit", "base:upgrade_honed")   # +2|+2
	check(id != "" and db.materialize(id), "a follower with a +2|+2 item")
	var plain = db.cards["base:recruit"]
	var pf = _game(PowerDials.DEFAULT_PRESET)
	var bal = _game(PowerDials.BALANCED_PRESET)
	var u = pf.summon(0, id)
	check(u["power"] == int(plain["power"]) + 2 and u["health"] == int(plain["health"]) + 2, "Power Fantasy: the item's +2|+2 in full")
	var v = bal.summon(0, id)
	check(v["power"] == int(plain["power"]) + 1 and v["health"] == int(plain["health"]) + 1, "Balanced: half the item's stats (%d|%d)" % [v["power"], v["health"]])
	check(bal.shown_stats(0, id) == [v["power"], v["health"]], "the hand shows what will be summoned")
	var champ = db.cards["base:veyra"]
	var c = bal.summon(0, "base:veyra")
	check(c["power"] == int(champ["power"]) and c["health"] == int(champ["health"]), "Balanced champions keep their printed stats")
	var d = pf.summon(0, "base:veyra")
	check(d["power"] == PowerFantasy.scale(int(champ["power"]), 1.25), "Power Fantasy champions x1.25")
	completed = true

func test_settings_migrate_and_switch():
	check(SettingsModel.migrate({})["power_preset"] == PowerDials.DEFAULT_PRESET, "a new or default profile: Power Fantasy")
	check(SettingsModel.migrate({"power_fantasy": "base:power_heroic"})["power_preset"] == "base:preset_heroic", "Heroic stays Heroic")
	check(SettingsModel.migrate({"power_fantasy": "base:power_normal"})["power_preset"] == PowerDials.CLASSIC, "Normal keeps the classic settings")
	check(SettingsModel.migrate({"enemy_strength": "printed"})["power_preset"] == PowerDials.CLASSIC, "another enemy strength keeps them too")
	check(SettingsModel.migrate({"power_preset": PowerDials.BALANCED_PRESET})["power_preset"] == PowerDials.BALANCED_PRESET, "a chosen preset sticks")
	check(PowerDials.resolve(db, PowerDials.choice(db, {"power_fantasy": "base:power_normal"})).is_empty(), "classic: no dials, the old level plays")
	var s = {}
	PowerDials.toggle_balanced(db, s)
	check(s["power_preset"] == PowerDials.BALANCED_PRESET, "the quick switch turns Balanced on")
	PowerDials.toggle_balanced(db, s)
	check(s["power_preset"] == PowerDials.DEFAULT_PRESET, "and back to Power Fantasy")
	PowerDials.set_dial(db, s, "base:dial_stars", "balanced")
	var ch = PowerDials.choice(db, s)
	check(ch["preset"] == PowerDials.CUSTOM and ch["steps"]["base:dial_stars"] == "balanced" and ch["steps"]["base:dial_cards"] == "power_fantasy", "one dial moved: custom")
	PowerDials.set_dial(db, s, "base:dial_stars", "power_fantasy")
	check(PowerDials.choice(db, s)["preset"] == PowerDials.DEFAULT_PRESET, "moved back: the preset again")
	var fz = PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": PowerDials.BALANCED_PRESET}))
	check(is_equal_approx(fz["reward_bonus"], 0.25), "Balanced pays 25% more")
	check(JSON.parse_string(JSON.stringify(fz)) != null, "the frozen block is JSON-safe")
	completed = true

# Dials freeze per battle: a battle started under them keeps them, one saved before the dials keeps its level.
func test_battles_freeze_their_dials():
	var ui = make_ui(9)
	ui.profile["settings"]["power_preset"] = PowerDials.BALANCED_PRESET
	check(ui.power_dials()["preset"] == PowerDials.BALANCED_PRESET and ui.is_balanced(), "the settings choose Balanced")
	ui.start_game("base:enc_hours", 21)
	check(ui.game.players[0]["pf"].has("by") and ui.game.players[0]["pf"]["champion_stats"] == 1.0, "an encounter plays with the dials")
	ui.profile["settings"]["power_preset"] = PowerDials.DEFAULT_PRESET
	check(not ui.is_balanced() and ui.power_preset_name() == "Power Fantasy", "switched back")
	completed = true

# The Settings page: presets and one row per dial; a step pressed moves that dial (custom), a preset sets them all.
func test_settings_page_moves_the_dials():
	var ui = make_ui(12)
	ui.profile["settings"]["power_preset"] = PowerDials.DEFAULT_PRESET
	ui.menus.show_settings()
	ui.menus.settings_screen.open_advanced("power")   # (the dials wait under ADVANCED since 2026-12-25)
	var row = ui.screen_root.find_child("Dial_dial_stars", true, false)
	check(row != null and ui.screen_root.find_child("PowerPresets", true, false) != null, "presets and dial rows on the page")
	if row != null:
		var b = row.find_child("Step_balanced", true, false)
		check(b != null, "a button per step")
		if b != null:
			b.pressed.emit()
	var ch = PowerDials.choice(db, ui.profile["settings"])
	check(ch["preset"] == PowerDials.CUSTOM and ch["steps"]["base:dial_stars"] == "balanced", "the star dial moved: " + str(ch))
	var pre = ui.screen_root.find_child("Preset_preset_balanced", true, false)
	check(pre != null, "the Balanced preset button")
	if pre != null:
		pre.pressed.emit()
	check(ui.is_balanced(), "Balanced chosen")
	completed = true
