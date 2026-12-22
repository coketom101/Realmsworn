extends "res://tests/suite.gd"
# Battle drama (src/ui/drama, 2026-12-22): units that react, deaths by cause, champions' final blows, marks on the
# table, music that follows the fight, vibration patterns, the chest and the pause before a legendary.
const Drama = preload("res://src/ui/drama/drama.gd")
const Fx = preload("res://src/ui/battle_fx.gd")
const Reactions = preload("res://src/ui/drama/unit_reactions.gd")
const Deaths = preload("res://src/ui/drama/death_looks.gd")
const Finishers = preload("res://src/ui/drama/finishers.gd")
const Scars = preload("res://src/ui/drama/board_scars.gd")
const FightMusic = preload("res://src/ui/drama/battle_music.gd")
const Chest = preload("res://src/ui/drama/reward_chest.gd")
const GoldPour = preload("res://src/ui/drama/gold_pour.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const Reveal = preload("res://src/ui/reward_reveal.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

func _unit(side, health, slot, more = {}):
	var u = {"side": side, "card": "base:recruit", "health": health, "power": 3, "slot": slot, "max": 6, "kw": [], "status": [], "cost": 2}
	u.merge(more, true)
	return u

func _snap(units, nexus = [20, 20]):
	return {"units": units, "nexus": nexus, "round": 2}

func _of(steps, anim):
	return steps.filter(func(s): return s["anim"] == anim)

func _full():
	Drama.level = "full"

func test_units_react_to_the_fight():
	_full()
	var before = _snap({1: _unit(0, 6, 0), 2: _unit(0, 6, 1), 3: _unit(1, 6, 0), 4: _unit(1, 6, 1), 5: _unit(1, 6, 2)})
	var after = _snap({1: _unit(0, 6, 0), 2: _unit(0, 2, 1), 4: _unit(1, 6, 1), 5: _unit(1, 6, 2)})
	var out = [{"anim": "lunge", "uid": 1, "target": 3, "at": 0.0}, {"anim": "lunge", "uid": 4, "target": 2, "at": 0.3},
		{"anim": "death", "uid": 3, "side": 1, "at": 0.2, "fall": true}, {"anim": "hit", "uid": 2, "side": 0, "amount": 4, "at": 0.45}]
	var got = _of(Reactions.steps(before, after, [], out, true), "react")
	var how = {}
	for s in got:
		how[s["how"]] = how.get(s["how"], []) + [s["uid"]]
	check(how.get("brace", []) == [2], "a unit about to be struck braces")
	check(how.get("roar", []) == [1] and how.get("cheer", []) == [2] or how.get("roar", []) == [1], "the killer roars")
	check(how.get("flinch", []).has(4) and not how["flinch"].has(5), "only the unit beside the dead one flinches")
	check(how.get("slump", []) == [2], "a unit at a third of its Health slumps")
	check(not how.get("cheer", []).has(2), "and does not cheer")
	check(Reactions.steps(before, after, [], out, false).size() == out.size(), "no reactions with reduced effects")
	Drama.level = "off"
	check(Reactions.steps(before, after, [], out, true).size() == out.size(), "none with the setting off")
	_full()
	check(Reactions.low(2, 6) and not Reactions.low(3, 6) and not Reactions.low(1, 1) and not Reactions.low(0, 6), "low is a third of its Health, never a 1-Health token")
	completed = true

func test_reactions_never_make_the_enemy_wait():
	check(Fx.TAIL_ANIMS.has("react"), "reactions are an after-touch: the next move does not wait for them")
	completed = true

func test_deaths_tell_what_killed():
	_full()
	var before = _snap({1: _unit(1, 3, 0, {"status": ["frostbite"]}), 2: _unit(1, 3, 1), 3: _unit(1, 3, 2), 4: _unit(1, 3, 3)})
	var out = []
	for uid in [1, 2, 3, 4]:
		out.append({"anim": "death", "uid": uid, "side": 1, "at": 0.1, "fall": true})
	out.append({"anim": "settle", "at": 0.2})
	Deaths.mark(before, [{"t": "zap", "dst": 2, "src": 9, "p": 0, "kind": "hurt"}, {"t": "strike", "dst": 3, "src": 9}], out, true)
	check(Deaths.look(out[0], "") == "ice", "a Frostbitten unit shatters")
	check(out[1]["by"] == "zap" and out[2]["by"] == "blow" and out[3]["by"] == "curse", "bolt, blow and curse are told apart")
	check(Deaths.look(out[1], "Cinderholt") == "ash" and Deaths.look(out[1], "Frostmere") == "ice", "a bolt kills with its region's element")
	check(Deaths.look(out[2], "Cinderholt") == "", "a plain blow falls as before")
	check(Deaths.look(out[3], "") == "shadow", "a curse melts it")
	check(float(out[4]["at"]) >= 0.7, "the survivors close up once it is gone")
	for look in Deaths.TIME:
		check(Deaths.SOUND.has(look) and Scars.LOOKS.has(look), "%s has its sound and its mark" % look)
	for fam in Fx.Entrance.FAMILY:
		check(Deaths.BY_FAMILY.has(fam), "%s says how its element kills" % fam)
	completed = true

func test_every_champion_has_its_own_final_blow():
	_full()
	var table = JSON.parse_string(FileAccess.get_file_as_string("res://assets/champion_fx.json"))
	var champs = table.get("champions", table)
	var seen = {}
	var bad = []
	for root in champs:
		if typeof(champs[root]) != TYPE_DICTIONARY:
			continue
		var ls = Finishers.layers(root, "Frostmere", Vector2(600, 500), Vector2(100, 200))
		var last = 0.0
		for l in ls:
			last = max(last, float(l.get("delay", 0.0)) + float(l["life"]))
		if ls.size() < 4 or ls.size() > 22 or last > Finishers.LAND + 1.25:
			bad.append(root)
		seen[JSON.stringify(ls)] = true
	check(bad.is_empty(), "every blow has its layers and ends in time: %s" % str(bad.slice(0, 5)))
	check(seen.size() > 280, "no two alike (%d different)" % seen.size())
	completed = true

func test_the_finisher_belongs_to_who_struck_last():
	_full()
	var before = _snap({1: _unit(0, 6, 0), 2: _unit(0, 6, 1, {"root": "base:veyra"})}, [20, 3])
	var out = [{"anim": "finisher", "loser": 1, "win": true, "at": 0.4, "slow": true}, {"anim": "flawless", "at": 0.6}]
	Finishers.mark(before, before, [{"t": "strike", "src": 2, "nexus": 1, "amount": 5}], out, true)
	check(out[0]["champ"] == "base:veyra" and out[0]["uid"] == 2 and out[0]["own"], "the champion that struck the last blow")
	check(is_equal_approx(out[1]["at"], 0.6 + Finishers.LAND), "the feats wait for it")
	var names = Fx.Juice.sound_times(out).map(func(s): return s[1])
	check(names.has("vs_whoosh") and names.has("explode"), "it winds up, then the Nexus goes")
	var won = [{"anim": "finisher", "loser": 1, "win": true, "at": 0.4, "slow": true}, {"anim": "flawless", "at": 0.6}]
	Finishers.mark(before, before, [{"t": "strike", "src": 2, "nexus": 1, "amount": 5}, {"t": "mission", "how": "won", "kind": "gate"}], won, true)
	check(not won[0].has("own") and is_equal_approx(won[1]["at"], 0.6), "a mission done leaves the Nexus standing: no blow on it, nothing waits")
	check(Fx.Camera.moments(won).is_empty(), "and the camera stays put")
	completed = true

func test_the_table_keeps_its_marks():
	_full()
	var steps = [{"anim": "zap", "uid": 3, "kind": "hurt", "at": 0.1}, {"anim": "hit", "uid": 3, "side": 1, "amount": 6, "at": 0.2},
		{"anim": "hit", "uid": 4, "side": 1, "amount": 2, "at": 0.2}, {"anim": "hit", "uid": 5, "side": 1, "amount": 12, "at": 0.3}, {"anim": "nexus_hit", "side": 1, "amount": 9, "at": 0.4}]
	var got = Scars.found(steps, func(_s): return "Cinderholt")
	var kinds = got.map(func(m): return m["kind"])
	check(got.size() == 3 and kinds.count("crack") == 2 and kinds.has("ash"), "fire scorches, big blows crack, small ones leave nothing: %s" % str(kinds))
	Scars.begin(-77)
	for i in range(40):
		Scars.keep("crack", Vector2(0.1 + 0.1 * (i % 9), 0.1 + 0.2 * (i / 9)), 0.3, i)
	check(Scars.marks.size() <= Scars.MOST, "never more than %d marks" % Scars.MOST)
	var n = Scars.marks.size()
	var m = Scars.marks[-1]
	Scars.keep("crack", Vector2(m["x"], m["y"]), 0.3, 1)
	check(Scars.marks.size() == n and float(m["size"]) > 0.3, "a second blow in the same place deepens the first")
	Scars.begin(-77)
	check(Scars.marks.size() == n, "a redraw keeps them")
	Scars.begin(-78)
	check(Scars.marks.is_empty(), "a new battle starts on a whole table")
	for kind in Scars.LOOKS:
		check(ResourceLoader.exists(Scars.FOLDER % Scars.LOOKS[kind]["pic"]), "%s has its painting" % kind)
	check(ResourceLoader.exists(Scars.FOLDER % "crater"), "and the crater")
	completed = true

func test_the_music_follows_the_fight():
	var calm = {"nexus": 20, "max": 20, "foe": 20, "foe_max": 20, "chain": 0}
	check(FightMusic.mood(calm)["mood"] == "calm", "calm")
	var b3 = FightMusic.mood(calm.merged({"chain": 3}, true))
	var b5 = FightMusic.mood(calm.merged({"chain": 5}, true))
	check(b3["mood"] == "build" and b5["k"] > b3["k"], "each card of a chain builds it")
	check(FightMusic.numbers(b5)["gain"] > FightMusic.numbers(b3)["gain"] and FightMusic.numbers(b3)["gain"] > FightMusic.MIX["calm"]["gain"], "louder as it builds")
	check(FightMusic.mood(calm.merged({"nexus": 3}, true))["mood"] == "low", "thin when your Nexus is nearly gone")
	check(FightMusic.mood(calm.merged({"nexus": 3, "lethal": true}, true))["mood"] == "win", "but a win in reach comes first")
	check(FightMusic.mood(calm.merged({"over": true}, true))["mood"] == "off", "over: as it is")
	check(FightMusic.can_win([5, 4, 3], 1, 7) and not FightMusic.can_win([5, 4, 3], 1, 8), "the enemy blocks your strongest attackers")
	check(not FightMusic.can_win([], 0, 5) and not FightMusic.can_win([9], 3, 5), "no attackers, or all blocked")
	var game = make_game()
	var s = FightMusic.read(game, 0)
	check(s["nexus"] == game.players[0]["nexus"] and FightMusic.MIX.has(FightMusic.mood(s)["mood"]), "reads a real battle")
	completed = true

func test_vibration_patterns_differ():
	var seen = {}
	for name in Haptics.PATTERNS:
		seen[JSON.stringify(Haptics.PATTERNS[name])] = true
		check(Haptics.RANK.has(name), "%s has a rank" % name)
		var end = -1
		for beat in Haptics.PATTERNS[name]:
			check(beat[0] > end and beat[1] >= 10 and beat[2] > 0.0 and beat[2] <= 1.0, "%s: beats in order, never overlapping" % name)
			end = beat[0] + beat[1]
		check(Haptics.pattern_ms(name) <= 900, "%s is over in under a second" % name)
	check(seen.size() == Haptics.PATTERNS.size(), "no two feel alike")
	var plan = [{"anim": "clash", "at": 0.1}, {"anim": "hit", "size": "huge", "at": 0.2}, {"anim": "hit", "size": "normal", "at": 0.2}, {"anim": "level_up", "at": 0.5},
		{"anim": "finisher", "at": 1.0, "win": true, "own": true}]
	check(Haptics.of_plan(plan, 0.6) == [[0.1, "block"], [0.2, "crit"], [0.5, "level_up"], [1.0, "blow"], [1.6, "win"]], "block, crit, level-up, blow, win")
	Haptics._busy_until = -100000
	Haptics.pattern("win", null)
	var n = Haptics.played.size()
	Haptics.pattern("block", null)
	check(Haptics.played.size() == n and not Haptics.due(9.0, Time.get_ticks_msec(), 0, 1.0), "a block never cuts into the win")
	Haptics._busy_until = -100000
	completed = true

func test_a_chest_is_held_open():
	check(Chest.due("power", "treasure") and Chest.due("loot", "boss") and not Chest.due("power", "encounter") and not Chest.due("champion", "boss"), "treasure stops and bosses")
	var c = 0.0
	for i in range(30):
		c = Chest.charge_after(c, true, 1.0 / 60.0)
	check(c > 0.4 and c < 1.0, "half a second is not enough")
	check(Chest.charge_after(c, false, 0.1) < c and Chest.charge_after(0.01, false, 1.0) == 0.0, "it settles when let go")
	var ui = make_ui(71)
	check(not ui.chest_on(), "tools and tests find the rewards at once")
	ui.free()
	completed = true

func test_gold_pours_into_the_purse():
	_full()
	check(GoldPour.coins(0) == 0 and GoldPour.coins(5) >= 5 and GoldPour.coins(400) > GoldPour.coins(20) and GoldPour.coins(99999) <= 22, "more gold, more coins, never a flood")
	var from = Vector2(500, 400)
	var to = Vector2(200, 20)
	check(GoldPour.path(from, to, Vector2(50, -50), 0.0) == from and GoldPour.path(from, to, Vector2(50, -50), 1.0).is_equal_approx(to), "from the pile to the purse")
	completed = true

func test_a_legendary_holds_its_breath():
	_full()
	var p = Reveal.plan(["rare", "legendary", "epic", "legendary"], "full")
	check(not p[0].has("hold") and p[1]["hold"] == Reveal.HOLD and not p[3].has("hold"), "the first legendary waits, once")
	check(p[2]["at"] - p[1]["at"] > Reveal.HOLD and Reveal.duration(p) > p[3]["at"], "what comes after it waits too")
	Drama.level = "off"
	check(not Reveal.plan(["legendary"], "full")[0].has("hold"), "not with the setting off")
	_full()
	completed = true

func test_the_setting():
	check(SettingsModel.DEFAULTS["battle_drama"] == "auto" and SettingsModel.TAB_KEYS["display"].has("battle_drama"), "Settings > Display")
	var ui = make_ui(72)
	for v in ["full", "light", "off"]:
		ui.profile["settings"]["battle_drama"] = v
		ui.apply_settings()
		check(Drama.level == v, "%s is applied" % v)
	ui.profile["settings"]["battle_drama"] = "full"
	ui.profile["settings"]["reduced_motion"] = true
	ui.apply_settings()
	check(Drama.level == "off", "reduce motion turns it off")
	ui.profile["settings"]["reduced_motion"] = false
	ui.profile["settings"]["battle_drama"] = "auto"
	ui.apply_settings()
	check(Drama.level == "full", "automatic: full on a PC")
	ui.free()
	Drama.level = "light"
	check(Drama.pieces(20) == 10 and Drama.pieces(1) == 1, "light: half the pieces")
	_full()
	completed = true
